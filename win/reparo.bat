@echo off

echo ============================================
echo Esse script foi criado por: Tomas Correa
echo GitHub: DevTomasC
echo Todos os creditos ao criador
echo ============================================
echo.

:: Verifica se o script esta sendo executado como Administrador
net session >nul 2>&1
if %errorLevel% == 0 (
    echo [OK] Executando com privilegios de Administrador.
) else (
    echo [ERRO] Por favor, clique com o botao direito e "Executar como Administrador".
    pause
    exit /b
)

echo ============================================
echo   INICIANDO MANUTENCAO DO SISTEMA
echo ============================================

:: 1. DISM - Repara a imagem de origem do Windows
echo.
echo [1/4] Reparando a imagem do Windows (DISM)...
DISM /Online /Cleanup-Image /RestoreHealth

:: 2. SFC - Repara arquivos de sistema corrompidos
echo.
echo [2/4] Verificando integridade dos arquivos (SFC)...
sfc /scannow

:: 3. CHKDSK Unidade D - Repara erros no sistema de arquivos da Unidade D
echo.
echo [3/4] Verificando a Unidade D...
chkdsk D: /f /x

:: 4. CHKDSK Unidade C - Agenda verificacao para o proximo boot
echo.
echo [4/4] Agendando verificacao da Unidade C para o proximo reinicio...
echo y | chkdsk C: /f

echo.
echo ============================================
echo   PROCEDIMENTOS CONCLUIDOS
echo ============================================
echo Pressione qualquer tecla para reiniciar o PC.
pause >nul
shutdown /r /t 0
