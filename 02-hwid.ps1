#Requires -RunAsAdministrator
<#
  ativacao por ticket digital (HWID). permanente.
  precisa do gatherosstate.exe - nao vem no windows instalado, sai da ISO.

  .\02-hwid.ps1             varre os drives montados
  .\02-hwid.ps1 -Iso D:\    usa a ISO que voce montou
  .\02-hwid.ps1 -Gs C:\x\gatherosstate.exe
#>
param(
    [string]$Iso,
    [string]$Gs,
    [string]$Work = 'C:\MAS'
)

$appId = '55c92734-d682-4d71-983e-d6ec3f16059f'
$slmgr = "$env:SystemRoot\System32\slmgr.vbs"

function fail($m) { Write-Host "erro: $m" -ForegroundColor Red; exit 1 }

New-Item -ItemType Directory $Work -Force | Out-Null
Push-Location $Work

# o defender mata o gerador no meio da execucao, e isso vira "o metodo nao funciona"
Add-MpPreference -ExclusionPath $Work -EA SilentlyContinue

if ($Gs) {
    if (!(Test-Path $Gs)) { fail "nao existe: $Gs" }
}
else {
    $raizes = @()
    if ($Iso) { $raizes += $Iso }
    $raizes += (Get-PSDrive -PSProvider FileSystem).Root

    foreach ($r in ($raizes | select -Unique)) {
        $hit = Get-ChildItem $r -Recurse -Filter gatherosstate.exe -File -EA SilentlyContinue |
               select -First 1
        if ($hit) { $Gs = $hit.FullName; break }
    }
    if (!$Gs) { fail 'gatherosstate.exe nao encontrado. monta a ISO e roda: .\02-hwid.ps1 -Iso D:\' }
}

Write-Host "gerador: $Gs"
cp $Gs .\gatherosstate.exe -Force

Write-Host 'gerando ticket...'
Remove-Item .\GenuineTicket.xml -EA SilentlyContinue
& .\gatherosstate.exe | Out-Null

# builds novas geram sem argumento, antigas querem -S
if (!(Test-Path .\GenuineTicket.xml) -or (Get-Item .\GenuineTicket.xml).Length -lt 100) {
    & .\gatherosstate.exe -S | Out-Null
    Start-Sleep 3
}
if (!(Test-Path .\GenuineTicket.xml) -or (Get-Item .\GenuineTicket.xml).Length -lt 100) {
    fail "ticket nao saiu. roda na mao: cd $Work ; .\gatherosstate.exe ; dir GenuineTicket.xml"
}

Write-Host ("ticket ok, {0} bytes" -f (Get-Item .\GenuineTicket.xml).Length)

# entrega pro clipsvc
$ok = $false
& "$env:SystemRoot\System32\ClipUp.exe" -v -o .\GenuineTicket.xml | Out-Null
if ($LASTEXITCODE -eq 0) { $ok = $true }

if (!$ok) {
    # algumas builds recusam a flag. o caminho alternativo e a pasta do servico.
    $dst = "$env:ProgramData\Microsoft\Windows\ClipSVC\GenuineTicket"
    New-Item -ItemType Directory $dst -Force | Out-Null
    cp .\GenuineTicket.xml $dst -Force
    Restart-Service ClipSVC -EA SilentlyContinue
    Start-Sleep 3
}

Write-Host 'ativando...'
cscript //nologo $slmgr /ato | Out-Null

for ($i = 0; $i -lt 10; $i++) {
    Start-Sleep 3
    $st = (Get-CimInstance SoftwareLicensingProduct -Filter `
           "ApplicationId='$appId' AND PartialProductKey IS NOT NULL" | select -First 1).LicenseStatus
    if ($st -eq 1) { break }
    Write-Host "  status $st"
}

if ($st -eq 1) {
    cscript //nologo $slmgr /xpr
    Write-Host 'ativado. a marca d agua cai em segundos e a personalizacao libera.' -ForegroundColor Green
}
else {
    Write-Host 'ticket entregue, status nao virou. o problema esta no clipsvc:' -ForegroundColor Red
    Write-Host '  Get-Service ClipSVC, sppsvc'
    Write-Host "  Get-WinEvent -LogName 'Microsoft-Windows-ClipSVC/Operational' -MaxEvents 20"
    Write-Host '  Restart-Service ClipSVC ; .\02-hwid.ps1'
    Write-Host 'plano b: .\03-kms.ps1'
}

Pop-Location
