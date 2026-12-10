@echo off
:: Procura arquivos com o mesmo conteudo (SHA-256) dentro de uma pasta.
::
:: Uso: arquivos-duplicados.bat [pasta]    (padrao: pasta do usuario)
setlocal EnableExtensions

set "PASTA=%~1"
if not defined PASTA set "PASTA=%USERPROFILE%"

if not exist "%PASTA%\" (
    echo Pasta nao encontrada: %PASTA%
    exit /b 1
)

set "RELATORIO=%CD%\relatorio-duplicados.txt"

> "%RELATORIO%" echo Arquivos duplicados em %PASTA%
>> "%RELATORIO%" echo Data: %DATE% %TIME%
>> "%RELATORIO%" echo.

echo Calculando hashes, pode demorar...

:: So calcula o hash de arquivos que tem o mesmo tamanho que outro (bem mais rapido).
:: Cada grupo de arquivos identicos sai separado por uma linha em branco.
>> "%RELATORIO%" 2>&1 powershell -NoProfile -Command ^
    "Get-ChildItem -LiteralPath $env:PASTA -Recurse -File -Force -ErrorAction SilentlyContinue |" ^
    "Where-Object Length -gt 0 | Group-Object Length | Where-Object Count -gt 1 |" ^
    "ForEach-Object Group | Get-FileHash -Algorithm SHA256 -ErrorAction SilentlyContinue |" ^
    "Group-Object Hash | Where-Object Count -gt 1 |" ^
    "ForEach-Object { $_.Group.Path; '' }"

echo.
echo Relatorio gerado em: %RELATORIO%
exit /b 0
