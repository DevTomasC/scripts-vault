<#
.SYNOPSIS
    Configuração inicial depois de formatar o Windows.

.DESCRIPTION
    Sincroniza o horário, dispara o Windows Update, instala programas básicos
    via winget, cria um administrador local de suporte, desativa o IPv6 e
    cria um ponto de restauração. Reinicia o PC ao final (com confirmação).
    Precisa de PowerShell 3.0+ e Administrador (o script se eleva sozinho).
#>

$ErrorActionPreference = 'Continue'

$UsuarioSuporte = 'SupportLocalAdmin'
$Programas = @(
    'Mozilla.Firefox'
    'Adobe.Acrobat.Reader.64-bit'
    '7zip.7zip'
    'AnyDeskSoftware.AnyDesk'
)

function Test-Administrador {
    $identidade = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identidade)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Write-Etapa {
    param([string]$Texto)
    Write-Host "[+] $Texto" -ForegroundColor Cyan
}

if (-not (Test-Administrador)) {
    if (-not $PSCommandPath) { throw 'Salve o script em um arquivo para poder elevar.' }
    Start-Process powershell.exe -Verb RunAs -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`""
    )
    exit
}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Etapa 'Sincronizando horário'
try {
    Set-Service W32Time -StartupType Automatic -ErrorAction Stop
    Start-Service W32Time -ErrorAction Stop
    w32tm /resync /force | Out-Null
} catch {
    Write-Warning "Não foi possível sincronizar o horário: $_"
}

Write-Etapa 'Windows Update'
if (Get-Command UsoClient.exe -ErrorAction SilentlyContinue) {
    UsoClient StartScan
    UsoClient StartDownload
    UsoClient StartInstall
} else {
    wuauclt /detectnow
    wuauclt /updatenow
}

Write-Etapa 'Programas via winget'
if (Get-Command winget.exe -ErrorAction SilentlyContinue) {
    winget source reset --force
    foreach ($programa in $Programas) {
        winget install --id $programa --exact --silent --scope machine --force `
            --accept-source-agreements --accept-package-agreements
    }
} else {
    Write-Warning 'winget não encontrado, pulando.'
}

Write-Etapa "Usuário administrador local ($UsuarioSuporte)"
if (Get-Command Get-LocalUser -ErrorAction SilentlyContinue) {
    if (-not (Get-LocalUser -Name $UsuarioSuporte -ErrorAction SilentlyContinue)) {
        $senha = Read-Host "Senha para $UsuarioSuporte" -AsSecureString
        New-LocalUser -Name $UsuarioSuporte -Password $senha -Description 'Administrador Local'
    }
    Add-LocalGroupMember -Group 'Administrators' -Member $UsuarioSuporte -ErrorAction SilentlyContinue
} else {
    Write-Warning 'Cmdlets de usuário local indisponíveis nesta versão do Windows.'
}

Write-Etapa 'Desativando IPv6'
if (Get-Command Disable-NetAdapterBinding -ErrorAction SilentlyContinue) {
    Disable-NetAdapterBinding -Name '*' -ComponentID ms_tcpip6 -Confirm:$false
}

Write-Etapa 'Ponto de restauração'
# ProductType 1 = Windows de estação de trabalho (servidores não têm restauração)
if ((Get-CimInstance Win32_OperatingSystem).ProductType -eq 1) {
    Enable-ComputerRestore -Drive 'C:\'
    Checkpoint-Computer -Description 'Post-Setup' -RestorePointType MODIFY_SETTINGS
}

Write-Host ''
if ((Read-Host 'Reiniciar o PC agora? [s/n]') -match '^(s|sim|y|yes)$') {
    Restart-Computer
}
