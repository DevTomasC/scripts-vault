@echo off
:: Para e desativa servicos do Windows que a maioria dos PCs nao usa
:: (Xbox, mapas, fax, sensores, busca indexada, SysMain etc).
:: Precisa de Administrador. Para desfazer: sc config <servico> start= demand
setlocal EnableExtensions

net session >nul 2>&1
if errorlevel 1 (
    echo Execute como Administrador.
    pause
    exit /b 1
)

set "SERVICOS=AJRouter AssignedAccessManagerSvc MapsBroker Fax BcastDVRUserService"
set "SERVICOS=%SERVICOS% GameInputSvc lfsvc SharedAccess AppVClient P2PIMSvc p2psvc"
set "SERVICOS=%SERVICOS% PNRPsvc PcaSvc QWAVE RemoteRegistry RemoteAccess"
set "SERVICOS=%SERVICOS% SensorDataService SensrSvc SensorService SCardSvr ScDeviceEnum"
set "SERVICOS=%SERVICOS% SSDPSRV SysMain TapiSrv TabletInputService upnphost"
set "SERVICOS=%SERVICOS% UevAgentService WalletService WerSvc WiaRpc wisvc WSearch"
set "SERVICOS=%SERVICOS% XboxGipSvc XblAuthManager XblGameSave XboxNetApiSvc"

for %%S in (%SERVICOS%) do (
    echo Desativando %%S
    sc config %%S start= disabled >nul
    sc stop %%S >nul 2>&1
)

echo.
echo Concluido.
pause
exit /b 0
