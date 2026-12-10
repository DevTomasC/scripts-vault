<#
.SYNOPSIS
    Deploy de um projeto com Docker Compose: git pull, rebuild, sobe e espera ficar saudável.

.PARAMETER Pasta
    Pasta do projeto (padrão: a pasta atual).

.PARAMETER ComposeFile
    Arquivo compose (padrão: docker-compose.server.yml).

.PARAMETER EnvFile
    Arquivo de variáveis de ambiente (padrão: backend/.env).

.PARAMETER EsperaSegundos
    Tempo máximo para os containers ficarem saudáveis (padrão: 180).

.PARAMETER LinhasDeLog
    Quantas linhas de log mostrar no final (padrão: 50).
#>
param(
    [string]$Pasta = '.',
    [string]$ComposeFile = 'docker-compose.server.yml',
    [string]$EnvFile = 'backend/.env',
    [int]$EsperaSegundos = 180,
    [int]$LinhasDeLog = 50
)

$ErrorActionPreference = 'Stop'

function Invoke-Externo {
    param([scriptblock]$Comando)
    & $Comando
    if ($LASTEXITCODE -ne 0) { throw "O comando falhou (código $LASTEXITCODE): $Comando" }
}

Set-Location -LiteralPath $Pasta

if (-not (Test-Path -LiteralPath $ComposeFile)) { throw "Arquivo compose não encontrado: $ComposeFile" }
if (-not (Test-Path -LiteralPath $EnvFile)) { throw "Arquivo de ambiente não encontrado: $EnvFile" }

Write-Host '[+] Atualizando o código' -ForegroundColor Cyan
Invoke-Externo { git pull }

Write-Host "[+] Subindo os containers (espera até ${EsperaSegundos}s)" -ForegroundColor Cyan
Invoke-Externo {
    docker compose -f $ComposeFile --env-file $EnvFile up -d --build --wait --wait-timeout $EsperaSegundos
}

Write-Host '[+] Últimos logs' -ForegroundColor Cyan
Invoke-Externo { docker compose -f $ComposeFile --env-file $EnvFile logs --tail=$LinhasDeLog }
