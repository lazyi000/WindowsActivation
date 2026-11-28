#Requires -RunAsAdministrator
# estado da ativacao. leitura apenas.
param([switch]$Json)

$appId = '55c92734-d682-4d71-983e-d6ec3f16059f'
$svc   = Get-CimInstance SoftwareLicensingService
$prod  = Get-CimInstance SoftwareLicensingProduct -Filter `
         "ApplicationId='$appId' AND PartialProductKey IS NOT NULL" | select -First 1

if (!$prod) { Write-Host 'nenhum produto licenciavel encontrado'; exit 1 }

$nomes = @{
    0 = 'nao ativado'
    1 = 'ativado'
    2 = 'graca'
    3 = 'graca OOB'
    4 = 'nao genuino'
    5 = 'notificacao'
    6 = 'graca estendida'
}

$st = [int]$prod.LicenseStatus

$info = [pscustomobject]@{
    edicao       = $prod.Name
    descricao    = $prod.Description
    chaveParcial = $prod.PartialProductKey
    status       = $st
    statusTexto  = $nomes[$st]
    carenciaDias = [math]::Round($prod.GracePeriodRemaining / 1440)
    rearmes      = $svc.RemainingWindowsReArmCount
    chaveBios    = $svc.OA3xOriginalProductKey
    biosDesc     = $svc.OA3xOriginalProductKeyDescription
}

if ($Json) { $info | ConvertTo-Json; exit 0 }
$info | Format-List

# o que fazer com isso
if ($st -eq 1) {
    Write-Host 'ja ativado.' -ForegroundColor Green
}
elseif ($info.chaveBios) {
    Write-Host 'a placa tem chave OEM propria. tenta:' -ForegroundColor Yellow
    Write-Host "  slmgr /ipk $($info.chaveBios)"
    Write-Host '  slmgr /ato'
}
elseif ($info.descricao -match 'OEM') {
    Write-Host 'canal OEM, BIOS sem chave. a licenca morreu com a placa antiga.' -ForegroundColor Yellow
    Write-Host 'caminho: .\02-hwid.ps1'
}
elseif ($info.descricao -match 'RETAIL') {
    Write-Host 'canal retail. se a licenca digital esta na sua conta microsoft:' -ForegroundColor Yellow
    Write-Host 'configuracoes > sistema > ativacao > solucionar problemas > troquei hardware'
    Write-Host 'se nao virar, .\02-hwid.ps1'
}
else {
    Write-Host 'sem ticket valido. roda .\02-hwid.ps1' -ForegroundColor Yellow
}

# quando "todos os metodos falharam", quase sempre foi isso
$threats = Get-MpThreatDetection -EA SilentlyContinue | sort InitialDetectionTime -Desc | select -First 3
if ($threats) {
    Write-Host ''
    Write-Host 'defender apagou algo recentemente:' -ForegroundColor DarkYellow
    $threats | select InitialDetectionTime, ThreatID | Format-Table -AutoSize
}

Write-Host ''
(cscript //nologo $env:SystemRoot\System32\slmgr.vbs /dlv) -match 'Product Key Channel|License Status|rearm'
