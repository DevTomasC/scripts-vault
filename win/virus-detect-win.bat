@echo off
setlocal EnableExtensions EnableDelayedExpansion

cls
echo ============================================
echo  VERIFICACAO BASICA DE VIRUS - WINDOWS
echo ============================================
echo.

set REPORT=%~dp0virus_scan_report.txt

(
echo ============================================
echo  RELATORIO DE VERIFICACAO DE SEGURANCA
echo ============================================
echo Data: %DATE% %TIME%
echo Autor: DevTomasC
echo GitHub: https://github.com/DevTomasC
echo.
) > "%REPORT%"

:: ================= WINDOWS DEFENDER STATUS =================
echo [+] Verificando status do Windows Defender...
(
echo --------------------------------------------
echo [WINDOWS DEFENDER - STATUS]
powershell -command "Get-MpComputerStatus"
echo.
) >> "%REPORT%"

:: ================= QUICK SCAN =================
echo [+] Executando scan rapido (Defender)...
(
echo --------------------------------------------
echo [SCAN RAPIDO - DEFENDER]
powershell -command "Start-MpScan -ScanType QuickScan"
echo.
) >> "%REPORT%"

:: ================= AMEACAS DETECTADAS =================
echo [+] Verificando ameacas detectadas...
(
echo --------------------------------------------
echo [AMEACAS DETECTADAS]
powershell -command "Get-MpThreat"
echo.
) >> "%REPORT%"

:: ================= PROCESSOS SUSPEITOS =================
echo [+] Listando processos em execucao...
(
echo --------------------------------------------
echo [PROCESSOS EM EXECUCAO]
tasklist
echo.
) >> "%REPORT%"

:: ================= STARTUP =================
echo [+] Verificando programas de inicializacao...
(
echo --------------------------------------------
echo [PROGRAMAS DE INICIALIZACAO]
wmic startup get Caption,Command
echo.
) >> "%REPORT%"

:: ================= CONEXOES ATIVAS =================
echo [+] Verificando conexoes de rede ativas...
(
echo --------------------------------------------
echo [CONEXOES DE REDE]
netstat -ano
echo.
) >> "%REPORT%"

:: ================= MRT =================
echo [+] Executando Microsoft Malicious Software Removal Tool (MRT)...
(
echo --------------------------------------------
echo [MRT - FERRAMENTA DA MICROSOFT]
mrt /F
echo.
) >> "%REPORT%"

(
echo ============================================
echo FIM DO RELATORIO
echo ============================================
) >> "%REPORT%"

echo.
echo Verificacao concluida.
echo Relatorio gerado em:
echo %REPORT%
pause
endlocal
