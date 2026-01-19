@echo off
:: ============================================================================
:: COMPATÍVEL: Windows 7+
:: EXECUÇÃO: .bat (requer Administrador)
:: ============================================================================

:: --- ELEVAÇÃO ---
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -ExecutionPolicy Bypass ^
      -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

cls

:: ============================================================================
:: 1) HORÁRIO
:: ============================================================================
sc config w32time start= auto >nul 2>&1
net start w32time >nul 2>&1
w32tm /resync /force >nul 2>&1

:: ============================================================================
:: 2) WINDOWS UPDATE (NATIVO)
:: ============================================================================
if exist "%SystemRoot%\System32\UsoClient.exe" (
    UsoClient StartScan
    UsoClient StartDownload
    UsoClient StartInstall
) else (
    wuauclt /detectnow
    wuauclt /updatenow
)

:: ============================================================================
:: 3) WINGET (OPCIONAL)
:: ============================================================================
where winget >nul 2>&1
if %errorlevel%==0 (
    winget source reset --force
    winget install --id Mozilla.Firefox --exact --silent --accept-source-agreements --accept-package-agreements --scope machine --force
    winget install --id Adobe.Acrobat.Reader.64-bit --exact --silent --accept-source-agreements --accept-package-agreements --scope machine --force
    winget install --id 7zip.7zip --exact --silent --accept-source-agreements --accept-package-agreements --scope machine --force
    winget install --id AnyDeskSoftware.AnyDesk --exact --silent --accept-source-agreements --accept-package-agreements --scope machine --force
)

:: ============================================================================
:: 4) USUÁRIO ADMIN LOCAL
:: ============================================================================
net user SupportLocalAdmin >nul 2>&1
if %errorlevel% neq 0 (
    net user SupportLocalAdmin Mudar123 /add
)
net localgroup Administrators SupportLocalAdmin /add >nul 2>&1

:: ============================================================================
:: 5) IPV6
:: ============================================================================
netsh interface ipv6 set disabledinterfaces all >nul 2>&1

:: ============================================================================
:: 6) PONTO DE RESTAURAÇÃO (via PowerShell)
:: ============================================================================
powershell -NoProfile -ExecutionPolicy Bypass ^
  -Command "if ((Get-CimInstance Win32_OperatingSystem).ProductType -eq 1) { Enable-ComputerRestore -Drive 'C:\'; Checkpoint-Computer -Description 'Post-Setup' -RestorePointType MODIFY_SETTINGS }"

:: ============================================================================
:: 7) FINALIZAÇÃO
:: ============================================================================
shutdown /r /t 0
exit
