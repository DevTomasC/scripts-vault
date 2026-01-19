@echo off
setlocal EnableExtensions EnableDelayedExpansion

cls
echo ============================================
echo  VERIFICADOR DE ARQUIVOS DUPLICADOS
echo ============================================
echo.

set REPORT=%~dp0duplicados_report.txt
set BASEDIR=C:\

(
echo ============================================
echo  RELATORIO DE ARQUIVOS DUPLICADOS
echo ============================================
echo Data: %DATE% %TIME%
echo Autor: DevTomasC
echo GitHub: https://github.com/DevTomasC
echo.
) > "%REPORT%"

echo [+] Gerando hashes dos arquivos (pode demorar)...

:: gera lista de hashes
for /r "%BASEDIR%" %%F in (*) do (
    certutil -hashfile "%%F" SHA256 2>nul | findstr /R /V "hash CertUtil" >> "%TEMP%\hashes.tmp"
)

echo [+] Comparando arquivos identicos...

:: identifica duplicados
for /f "tokens=1,* delims=:" %%A in ('findstr /I /N "." "%TEMP%\hashes.tmp"') do (
    set LINE=%%B
    for /f "tokens=1,*" %%H in ("!LINE!") do (
        findstr /I "%%H" "%TEMP%\hashes.tmp" | find /c ":" > "%TEMP%\count.tmp"
        set /p COUNT=<"%TEMP%\count.tmp"
        if !COUNT! GTR 1 (
            echo Arquivos duplicados encontram-se em: %%H>>"%REPORT%"
        )
    )
)

del "%TEMP%\hashes.tmp" "%TEMP%\count.tmp" 2>nul

(
echo.
echo ============================================
echo FIM DO RELATORIO
echo ============================================
)>>"%REPORT%"

echo.
echo Verificacao concluida.
echo Relatorio gerado em:
echo %REPORT%
pause
endlocal
