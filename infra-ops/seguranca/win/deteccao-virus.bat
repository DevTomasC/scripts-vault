@echo off
:: Checagem basica de seguranca com o Windows Defender: status, ameacas,
:: processos, inicializacao e conexoes. Precisa de Administrador.
:: Use "deteccao-virus.bat /scan" para rodar tambem um scan rapido.
setlocal EnableExtensions

net session >nul 2>&1
if errorlevel 1 (
    echo Execute como Administrador.
    pause
    exit /b 1
)

set "RELATORIO=%CD%\relatorio-seguranca.txt"

> "%RELATORIO%" echo Verificacao basica de seguranca (Windows)
>> "%RELATORIO%" echo Data: %DATE% %TIME%
>> "%RELATORIO%" echo Host: %COMPUTERNAME%

call :secao "Status do Windows Defender"
>> "%RELATORIO%" 2>&1 powershell -NoProfile -Command "Get-MpComputerStatus | Format-List"

if /i "%~1"=="/scan" (
    echo      scan rapido em andamento, aguarde...
    call :secao "Scan rapido"
    >> "%RELATORIO%" 2>&1 powershell -NoProfile -Command "Start-MpScan -ScanType QuickScan; 'Scan concluido.'"
)

call :secao "Ameacas detectadas"
>> "%RELATORIO%" 2>&1 powershell -NoProfile -Command "$t = Get-MpThreat; if ($t) { $t | Format-List } else { 'Nenhuma ameaca registrada.' }"

call :secao "Processos em execucao"
>> "%RELATORIO%" 2>&1 tasklist

call :secao "Programas de inicializacao"
>> "%RELATORIO%" 2>&1 powershell -NoProfile -Command "Get-CimInstance Win32_StartupCommand | Format-Table Name,Command,Location -AutoSize -Wrap"

call :secao "Conexoes de rede"
>> "%RELATORIO%" 2>&1 netstat -ano

echo.
echo Relatorio gerado em: %RELATORIO%
pause
exit /b 0

:secao
echo [+] %~1
>> "%RELATORIO%" echo.
>> "%RELATORIO%" echo --- %~1 ---
exit /b 0
