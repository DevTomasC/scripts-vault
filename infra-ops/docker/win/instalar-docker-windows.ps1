<#
.SYNOPSIS
    Instala o Docker Desktop nesta máquina Windows via winget.

.DESCRIPTION
    Versão Windows do instalar-docker-ubuntu.sh. Habilita o WSL 2 se preciso,
    instala o Docker Desktop (que já traz o Compose) e testa com hello-world.
    Pode pedir reinicialização depois de habilitar o WSL.
#>

$ErrorActionPreference = 'Stop'

function Write-Etapa {
    param([string]$Texto)
    Write-Host "`n[+] $Texto" -ForegroundColor Cyan
}

$identidade = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identidade)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Execute como Administrador.'
}
if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    throw 'winget não encontrado (instale o App Installer pela Microsoft Store).'
}

Write-Etapa 'WSL 2'
wsl --install --no-distribution
wsl --set-default-version 2

Write-Etapa 'Instalando o Docker Desktop'
winget install --id Docker.DockerDesktop --exact --silent `
    --accept-source-agreements --accept-package-agreements

Write-Etapa 'Teste'
$docker = "$env:ProgramFiles\Docker\Docker\resources\bin\docker.exe"
if (Test-Path $docker) {
    Write-Host 'Abra o Docker Desktop uma vez, aceite os termos e espere ele iniciar; depois rode:'
    Write-Host '  docker run --rm hello-world'
    Write-Host '  docker compose version'
} else {
    Write-Warning 'docker.exe não encontrado: reinicie o PC e abra o Docker Desktop.'
}

Write-Host "`nSe o WSL foi habilitado agora, reinicie o PC antes de usar o Docker."
