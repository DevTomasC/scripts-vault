# ==============================================================================
# COMPATÍVEL: Windows 7+ / PowerShell 3.0+
# EXECUÇÃO: somente via .ps1
# ==============================================================================

# --- ELEVAÇÃO ---
if (-not ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {

    if (-not $PSCommandPath) { exit 1 }
    Start-Process powershell.exe -Verb RunAs -ArgumentList @(
        '-NoProfile','-ExecutionPolicy','Bypass','-File',"`"$PSCommandPath`""
        
    )
    exit
}

Clear-Host
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# ==============================================================================
# 1) HORÁRIO
# ==============================================================================
try {
    Set-Service W32Time -StartupType Automatic -ErrorAction Stop
    Start-Service W32Time -ErrorAction Stop
    w32tm /resync /force | Out-Null
} catch {}

# ==============================================================================
# 2) WINDOWS UPDATE (NATIVO / SEM MÓDULOS)
# ==============================================================================
try {
    if (Get-Command UsoClient.exe -ErrorAction SilentlyContinue) {
        UsoClient StartScan
        UsoClient StartDownload
        UsoClient StartInstall
    } else {
        wuauclt /detectnow
        wuauclt /updatenow
    }
} catch {}

# ==============================================================================
# 3) WINGET (OPCIONAL)
# ==============================================================================
if (Get-Command winget.exe -ErrorAction SilentlyContinue) {

    try { winget source reset --force } catch {}

    $apps = @(
        'Mozilla.Firefox',
        'Adobe.Acrobat.Reader.64-bit',
        '7zip.7zip',
        'AnyDeskSoftware.AnyDesk'
    )

    foreach ($app in $apps) {
        try {
            winget install --id $app --exact --silent `
                --accept-source-agreements --accept-package-agreements `
                --scope machine --force
        } catch {}
    }
}

# ==============================================================================
# 4) USUÁRIO ADMIN LOCAL (SE SUPORTADO)
# ==============================================================================
if (Get-Command Get-LocalUser -ErrorAction SilentlyContinue) {
    $user = 'SupportLocalAdmin'
    $pass = ConvertTo-SecureString 'Mudar123' -AsPlainText -Force

    if (-not (Get-LocalUser -Name $user -ErrorAction SilentlyContinue)) {
        New-LocalUser -Name $user -Password $pass -Description 'Administrador Local'
    }
    Add-LocalGroupMember -Group 'Administrators' -Member $user -ErrorAction SilentlyContinue
}

# ==============================================================================
# 5) IPV6 (SE SUPORTADO)
# ==============================================================================
try {
    if (Get-Command Disable-NetAdapterBinding -ErrorAction SilentlyContinue) {
        Disable-NetAdapterBinding -Name "*" -ComponentID ms_tcpip6 -Confirm:$false
    }
} catch {}

# ==============================================================================
# 6) PONTO DE RESTAURAÇÃO (PRO / ENT)
# ==============================================================================
try {
    if ((Get-CimInstance Win32_OperatingSystem).ProductType -eq 1) {
        Enable-ComputerRestore -Drive 'C:\'
        Checkpoint-Computer -Description 'Post-Setup' -RestorePointType MODIFY_SETTINGS
    }
} catch {}

# ==============================================================================
# 7) FINALIZAÇÃO
# ==============================================================================
shutdown /r /t 0
exit
