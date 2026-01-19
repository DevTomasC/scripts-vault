@echo off
setlocal EnableExtensions EnableDelayedExpansion

cls
echo ============================================
echo  AUTO SCAN GLOBAL DO WINDOWS
echo ============================================
echo.

set REPORT=%~dp0scan_report.txt

(
echo ============================================
echo  RELATORIO DE SAUDE DO SISTEMA
echo ============================================
echo Data: %DATE% %TIME%
echo Autor: DevTomasC
echo GitHub: https://github.com/DevTomasC
echo.
) > "%REPORT%"

:: ================= WINDOWS =================
echo [+] Sistema Operacional...
(
echo --------------------------------------------
echo [SISTEMA OPERACIONAL]
ver
systeminfo | findstr /B /C:"OS Name" /C:"OS Version"
echo.
) >> "%REPORT%"

:: ================= SFC =================
echo [+] Integridade do sistema (SFC)...
(
echo --------------------------------------------
echo [INTEGRIDADE DO SISTEMA - SFC]
sfc /verifyonly
echo.
) >> "%REPORT%"

:: ================= DISM =================
echo [+] Imagem do Windows (DISM)...
(
echo --------------------------------------------
echo [IMAGEM DO WINDOWS - DISM]
DISM /Online /Cleanup-Image /CheckHealth
DISM /Online /Cleanup-Image /ScanHealth
echo.
) >> "%REPORT%"

:: ================= HARDWARE =================
echo [+] Hardware com problema...
(
echo --------------------------------------------
echo [HARDWARE COM ERRO]
pnputil /enum-devices /problem
echo.
) >> "%REPORT%"

:: ================= DRIVERS =================
echo [+] Drivers instalados...
(
echo --------------------------------------------
echo [DRIVERS INSTALADOS]
driverquery
echo.
) >> "%REPORT%"

echo [+] Drivers de terceiros...
(
echo --------------------------------------------
echo [DRIVERS DE TERCEIROS]
pnputil /enum-drivers
echo.
) >> "%REPORT%"

:: ================= MEMORIA =================
echo [+] Memoria fisica e virtual...
(
echo --------------------------------------------
echo [MEMORIA FISICA]
systeminfo | findstr /C:"Total Physical Memory" /C:"Available Physical Memory"
echo.
echo [MEMORIA VIRTUAL / PAGEFILE]
reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" /v PagingFiles
echo.
) >> "%REPORT%"

:: ================= DISCO =================
echo [+] Scan de disco...
(
echo --------------------------------------------
echo [DISCO - SCAN]
) >> "%REPORT%"

for %%D in (C D E F G) do (
    if exist %%D:\ (
        (
        echo --- Unidade %%D ---
        chkdsk %%D: /scan
        echo.
        ) >> "%REPORT%"
    )
)

(
echo ============================================
echo FIM DO RELATORIO
echo ============================================
) >> "%REPORT%"

echo.
echo Scan finalizado com sucesso.
echo Relatorio gerado em:
echo %REPORT%
pause
endlocal
