#Requires -RunAsAdministrator
<#
  plano b: ativacao por KMS. vale 180 dias, depois roda de novo.
  depende de servidor publico, entao vive caindo.
#>
param(
    [string[]]$Servidor = @(
        'kms.digiboy.ir',
        'kms8.msguides.com',
        'kms.loli.best',
        'kms.cangshui.net'
    )
)

$appId = '55c92734-d682-4d71-983e-d6ec3f16059f'
$slmgr = "$env:SystemRoot\System32\slmgr.vbs"

# GVLK - chave publica da microsoft, so troca o canal pra KMS. nao ativa sozinha.
$gvlk = @{
    'Professional'            = 'W269N-WFGWX-YVC9B-4J6C9-T83GX'
    'ProfessionalN'           = 'MH37W-N47XK-V7XM9-C7227-GCQG9'
    'ProfessionalEducation'   = '6TP4R-GNPTD-KYYHQ-7B7DP-J447Y'
    'ProfessionalWorkstation' = 'NRG8B-VKK3Q-CXVCJ-9G2XF-6Q84J'
    'Enterprise'              = 'NPPR9-FWDCX-D2C8J-H872K-2YT43'
    'EnterpriseN'             = 'DCPHK-NFMTC-H88MJ-PFHPY-QJ4BJ'
    'Education'               = 'NW6C2-QMPVW-D7KKK-3GKT6-VCFB2'
    'EducationN'              = '2WH4N-8QGBV-H22JP-CT43Q-MDWWJ'
    'Core'                    = 'TX9XD-98N7V-6WMQ6-BX7FG-H8Q99'
    'CoreN'                   = '7HNRX-D7KGG-3K4RQ-4WPJ4-YTDFH'
    'CoreSingleLanguage'      = '7HNRX-D7KGG-3K4RQ-4WPJ4-YTDFH'
    'ServerStandard'          = 'VDYBN-27WPP-V4HQT-9VMD4-VMK7H'
    'ServerDatacenter'        = 'WX4NM-KYWYW-QJJR4-XV3QB-6VM33'
}

$ed = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID
Write-Host "edicao: $ed"

$key = $gvlk[$ed]
if (!$key) {
    # edicao fora da lista. pro resolve a maioria dos casos de home/pro.
    $key = $gvlk['Professional']
    Write-Host "edicao nao mapeada, indo de Pro: $key" -ForegroundColor Yellow
}

cscript //nologo $slmgr /ipk $key | Out-Null

$ativo = $false
foreach ($s in $Servidor) {
    Write-Host "tentando $s"
    $r = cscript //nologo $slmgr /skms $s 2>&1
    if ($r -notmatch 'successfully|alterad|atualizad') {
        Write-Host '  servidor fora do ar'
        continue
    }

    cscript //nologo $slmgr /ato | Out-Null
    Start-Sleep 4

    $st = (Get-CimInstance SoftwareLicensingProduct -Filter `
           "ApplicationId='$appId' AND PartialProductKey IS NOT NULL" | select -First 1).LicenseStatus
    if ($st -eq 1) { $ativo = $true; Write-Host "  ativado por $s" -ForegroundColor Green; break }
    Write-Host "  respondeu mas nao ativou (status $st)"
}

if ($ativo) {
    cscript //nologo $slmgr /xpr
    Write-Host 'vale 180 dias. roda de novo quando vencer.' -ForegroundColor Green
}
else {
    Write-Host 'nenhum servidor respondeu. nao e a placa mae, e rede ou servidor fora.' -ForegroundColor Red
    Write-Host 'tenta .\02-hwid.ps1 (nao depende de rede) ou slui 4 (telefone).'
}
