@echo off
setlocal EnableExtensions EnableDelayedExpansion

cls
echo ============================================
echo  TESTE GLOBAL DE REDE - WINDOWS
echo ============================================
echo.

set REPORT=%~dp0network_report.txt

(
echo ============================================
echo  RELATORIO DE SAUDE DA REDE
echo ============================================
echo Data: %DATE% %TIME%
echo Autor: DevTomasC
echo GitHub: https://github.com/DevTomasC
echo.
) > "%REPORT%"

:: ================= INTERFACES =================
echo [+] Interfaces de rede...
(
echo --------------------------------------------
echo [INTERFACES DE REDE]
ipconfig /all
echo.
) >> "%REPORT%"

:: ================= ROTAS =================
echo [+] Rotas e gateway...
(
echo --------------------------------------------
echo [ROTAS / GATEWAY]
route print
echo.
) >> "%REPORT%"

:: ================= DNS =================
echo [+] Configuracao DNS...
(
echo --------------------------------------------
echo [DNS]
nslookup google.com
echo.
) >> "%REPORT%"

:: ================= PING GATEWAY =================
echo [+] Teste de conectividade local (gateway)...
for /f "tokens=3" %%G in ('route print ^| findstr /R "0.0.0.0 *0.0.0.0"') do set GW=%%G

(
echo --------------------------------------------
echo [TESTE GATEWAY]
ping -n 4 %GW%
echo.
) >> "%REPORT%"

:: ================= INTERNET IP =================
echo [+] Teste de conectividade externa (IP)...
(
echo --------------------------------------------
echo [TESTE INTERNET - IP]
ping -n 4 8.8.8.8
echo.
) >> "%REPORT%"

:: ================= INTERNET DNS =================
echo [+] Teste de resolucao DNS...
(
echo --------------------------------------------
echo [TESTE INTERNET - DNS]
ping -n 4 google.com
echo.
) >> "%REPORT%"

:: ================= TRACERT =================
echo [+] Teste de rota (tracert)...
(
echo --------------------------------------------
echo [TRACERT]
tracert google.com
echo.
) >> "%REPORT%"

:: ================= PORTAS =================
echo [+] Teste de portas HTTP/HTTPS...
(
echo --------------------------------------------
echo [TESTE DE PORTAS]
powershell -command "Test-NetConnection google.com -Port 80"
powershell -command "Test-NetConnection google.com -Port 443"
echo.
) >> "%REPORT%"

:: ================= ESTATISTICAS =================
echo [+] Estatisticas de interface...
(
echo --------------------------------------------
echo [ESTATISTICAS DE INTERFACE]
netstat -e
echo.
) >> "%REPORT%"

(
echo ============================================
echo FIM DO RELATORIO
echo ============================================
) >> "%REPORT%"

echo.
echo Testes de rede finalizados.
echo Relatorio gerado em:
echo %REPORT%
pause
endlocal
