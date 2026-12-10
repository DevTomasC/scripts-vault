@echo off
:: Diagnostico de rede: interfaces, rotas, DNS, latencia e portas basicas.
:: Salva o resultado em relatorio-rede.txt.
setlocal EnableExtensions

set "RELATORIO=%CD%\relatorio-rede.txt"
set "HOST_TESTE=google.com"

> "%RELATORIO%" echo Teste de rede (Windows)
>> "%RELATORIO%" echo Data: %DATE% %TIME%
>> "%RELATORIO%" echo Host: %COMPUTERNAME%

:: Gateway padrao = proximo salto da rota 0.0.0.0/0 com menor metrica
set "GATEWAY="
for /f %%G in ('powershell -NoProfile -Command "(Get-NetRoute -DestinationPrefix 0.0.0.0/0 | Sort-Object RouteMetric | Select-Object -First 1).NextHop"') do set "GATEWAY=%%G"

call :secao "Interfaces"
>> "%RELATORIO%" 2>&1 ipconfig /all

call :secao "Rotas"
>> "%RELATORIO%" 2>&1 route print

call :secao "DNS"
>> "%RELATORIO%" 2>&1 nslookup %HOST_TESTE%

call :secao "Ping no gateway"
if defined GATEWAY (
    >> "%RELATORIO%" 2>&1 ping -n 4 %GATEWAY%
) else (
    >> "%RELATORIO%" echo Nenhum gateway padrao encontrado.
)

call :secao "Ping em 8.8.8.8 (internet sem DNS)"
>> "%RELATORIO%" 2>&1 ping -n 4 8.8.8.8

call :secao "Ping em %HOST_TESTE% (internet com DNS)"
>> "%RELATORIO%" 2>&1 ping -n 4 %HOST_TESTE%

call :secao "Tracert"
>> "%RELATORIO%" 2>&1 tracert -h 15 %HOST_TESTE%

call :secao "Portas HTTP/HTTPS"
>> "%RELATORIO%" 2>&1 powershell -NoProfile -Command "foreach ($p in 80,443) { Test-NetConnection %HOST_TESTE% -Port $p | Format-List ComputerName,RemotePort,TcpTestSucceeded }"

call :secao "Estatisticas das interfaces"
>> "%RELATORIO%" 2>&1 netstat -e

echo.
echo Relatorio gerado em: %RELATORIO%
pause
exit /b 0

:secao
echo [+] %~1
>> "%RELATORIO%" echo.
>> "%RELATORIO%" echo --- %~1 ---
exit /b 0
