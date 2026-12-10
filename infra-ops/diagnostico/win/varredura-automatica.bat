@echo off
:: Coleta informacoes do sistema (SO, integridade, drivers, memoria, discos)
:: e salva em relatorio-varredura.txt. Precisa de Administrador.
setlocal EnableExtensions

net session >nul 2>&1
if errorlevel 1 (
    echo Execute como Administrador.
    pause
    exit /b 1
)

set "RELATORIO=%CD%\relatorio-varredura.txt"

> "%RELATORIO%" echo Varredura do sistema (Windows)
>> "%RELATORIO%" echo Data: %DATE% %TIME%
>> "%RELATORIO%" echo Host: %COMPUTERNAME%

call :secao "Sistema operacional"
>> "%RELATORIO%" ver
>> "%RELATORIO%" systeminfo | findstr /B /C:"OS Name" /C:"OS Version"

call :secao "Integridade dos arquivos (SFC)"
>> "%RELATORIO%" 2>&1 sfc /verifyonly

call :secao "Imagem do Windows (DISM)"
>> "%RELATORIO%" 2>&1 DISM /Online /Cleanup-Image /CheckHealth
>> "%RELATORIO%" 2>&1 DISM /Online /Cleanup-Image /ScanHealth

call :secao "Dispositivos com problema"
>> "%RELATORIO%" 2>&1 pnputil /enum-devices /problem

call :secao "Drivers instalados"
>> "%RELATORIO%" 2>&1 driverquery

call :secao "Drivers de terceiros"
>> "%RELATORIO%" 2>&1 pnputil /enum-drivers

call :secao "Memoria"
>> "%RELATORIO%" systeminfo | findstr /C:"Total Physical Memory" /C:"Available Physical Memory"
>> "%RELATORIO%" 2>&1 reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" /v PagingFiles

call :secao "Discos (chkdsk somente leitura)"
for %%D in (C D E F G) do (
    if exist %%D:\ (
        >> "%RELATORIO%" echo Unidade %%D:
        >> "%RELATORIO%" 2>&1 chkdsk %%D: /scan
    )
)

echo.
echo Relatorio gerado em: %RELATORIO%
pause
exit /b 0

:secao
echo [+] %~1
>> "%RELATORIO%" echo.
>> "%RELATORIO%" echo --- %~1 ---
exit /b 0
