@echo off
:: Configuracao inicial depois de formatar: hora, updates, programas basicos,
:: usuario de suporte, IPv6 e ponto de restauracao. Windows 7 ou mais novo.
setlocal EnableExtensions

:: Se nao for administrador, relanca a si mesmo elevado.
net session >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

set "USUARIO_SUPORTE=SupportLocalAdmin"

echo [1/6] Sincronizando horario
sc config w32time start= auto >nul 2>&1
net start w32time >nul 2>&1
w32tm /resync /force >nul 2>&1

echo [2/6] Windows Update
if exist "%SystemRoot%\System32\UsoClient.exe" (
    UsoClient StartScan
    UsoClient StartDownload
    UsoClient StartInstall
) else (
    wuauclt /detectnow
    wuauclt /updatenow
)

echo [3/6] Programas via winget
where winget >nul 2>&1
if errorlevel 1 (
    echo winget nao encontrado, pulando.
) else (
    winget source reset --force
    for %%A in (Mozilla.Firefox Adobe.Acrobat.Reader.64-bit 7zip.7zip AnyDeskSoftware.AnyDesk) do (
        winget install --id %%A --exact --silent --scope machine --force ^
            --accept-source-agreements --accept-package-agreements
    )
)

echo [4/6] Usuario administrador local (%USUARIO_SUPORTE%)
net user %USUARIO_SUPORTE% >nul 2>&1
if errorlevel 1 (
    set /p "SENHA=Senha para %USUARIO_SUPORTE%: "
    net user %USUARIO_SUPORTE% "%SENHA%" /add
)
net localgroup Administrators %USUARIO_SUPORTE% /add >nul 2>&1

echo [5/6] Desativando IPv6
netsh interface ipv6 set disabledinterfaces all >nul 2>&1

echo [6/6] Ponto de restauracao
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "if ((Get-CimInstance Win32_OperatingSystem).ProductType -eq 1) { Enable-ComputerRestore -Drive 'C:\'; Checkpoint-Computer -Description 'Post-Setup' -RestorePointType MODIFY_SETTINGS }"

echo.
choice /m "Reiniciar o PC agora"
if not errorlevel 2 shutdown /r /t 0
exit /b 0
