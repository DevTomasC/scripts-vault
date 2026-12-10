@echo off
:: Reparo do Windows: DISM, SFC e chkdsk. Precisa de Administrador.
:: Ao final oferece reiniciar o PC (o chkdsk do C: so roda no proximo boot).
setlocal EnableExtensions

net session >nul 2>&1
if errorlevel 1 (
    echo Execute como Administrador (botao direito, "Executar como administrador").
    pause
    exit /b 1
)

echo [1/4] DISM: reparando a imagem do Windows
DISM /Online /Cleanup-Image /RestoreHealth

echo.
echo [2/4] SFC: verificando arquivos do sistema
sfc /scannow

echo.
echo [3/4] chkdsk D:
if exist D:\ (
    chkdsk D: /f /x
) else (
    echo Unidade D: nao encontrada, pulando.
)

echo.
echo [4/4] chkdsk C: agendado para o proximo boot
echo y | chkdsk C: /f

echo.
choice /m "Reiniciar o PC agora"
if not errorlevel 2 shutdown /r /t 0
exit /b 0
