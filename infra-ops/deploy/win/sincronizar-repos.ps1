<#
.SYNOPSIS
    Sincroniza os repositórios git de várias máquinas Linux via SSH.

.DESCRIPTION
    Para cada IP, roda o sincronizar-repos-local.sh lá (git fetch + pull --ff-only
    só em repositórios limpos) e mostra a situação de cada repositório.

.PARAMETER Hosts
    IPs das máquinas (ex.: -Hosts 10.0.0.1,10.0.0.2). Se omitido, o script pergunta.

.PARAMETER User
    Usuário SSH nas máquinas.

.PARAMETER Pasta
    Pasta com os repositórios na máquina remota (padrão: ~/projects).

.PARAMETER SoStatus
    Só informa a situação, sem puxar nada.
#>
param(
    [string[]]$Hosts,
    [string]$User = 'administrator',
    [string]$Pasta,
    [switch]$SoStatus
)

$ErrorActionPreference = 'Continue'

$Local   = Join-Path $PSScriptRoot '..\sincronizar-repos-local.sh'
$SshOpts = @('-o', 'ConnectTimeout=10')

if (-not (Test-Path -LiteralPath $Local)) { throw "Script não encontrado: $Local" }

if (-not $Hosts) { $Hosts = Read-Host 'IPs das máquinas, separados por vírgula ou espaço' }
$Hosts = @($Hosts -split '[,;\s]+' | Where-Object { $_ })

if (-not $Hosts) { throw 'Nenhum IP informado.' }
$invalidos = $Hosts | Where-Object { -not ($_ -as [System.Net.IPAddress]) -or $_ -notmatch '^(\d{1,3}\.){3}\d{1,3}$' }
if ($invalidos) { throw "IP inválido: $($invalidos -join ', ')" }

$argumentos = @()
if ($SoStatus) { $argumentos += '--so-status' }
if ($Pasta) { $argumentos += '-p', "'$Pasta'" }

# O .sh precisa chegar com fim de linha LF.
$conteudo = (Get-Content -LiteralPath $Local -Raw) -replace "`r`n", "`n"

foreach ($ip in $Hosts) {
    Write-Host "`n===== $ip =====" -ForegroundColor Cyan
    $conteudo | ssh @SshOpts "$User@$ip" "bash -s -- $($argumentos -join ' ')"
    if ($LASTEXITCODE -ne 0) { Write-Host "Falha ao conectar ou executar em $ip" -ForegroundColor Yellow }
}
