<#
.SYNOPSIS
    Instala e configura o agente SentinelOne nesta máquina Windows.

.DESCRIPTION
    Versão Windows do configurar-sentinelone.sh: coleta prévia, confirmação,
    instalação do .msi com o token do grupo e validação do serviço.
    Se o agente já estiver instalado, a instalação é ignorada.

.PARAMETER Instalador
    Caminho do instalador .msi do SentinelOne.

.PARAMETER Token
    Site/Scope Token do grupo. Se omitido, é pedido sem eco.

.EXAMPLE
    .\configurar-sentinelone.ps1 -Instalador C:\temp\SentinelInstaller.msi
#>
param(
    [Parameter(Mandatory)][string]$Instalador,
    [string]$Token
)

$ErrorActionPreference = 'Stop'

$NomeServico = 'SentinelAgent'
$EsperaRegistroSegundos = 30

function Write-Etapa {
    param([string]$Texto)
    Write-Host "`n[+] $Texto" -ForegroundColor Cyan
}

$identidade = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identidade)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Execute como Administrador.'
}

$jaInstalado = [bool](Get-Service -Name $NomeServico -ErrorAction SilentlyContinue)

if (-not $jaInstalado -and -not (Test-Path -LiteralPath $Instalador)) {
    throw "Instalador não encontrado: $Instalador"
}

Write-Etapa 'Coleta prévia (somente leitura)'
$so = Get-CimInstance Win32_OperatingSystem
"Sistema: $($so.Caption) $($so.Version) ($($so.OSArchitecture))"
Get-PSDrive -Name C | Format-Table Name, @{ n = 'Livre (GB)'; e = { [math]::Round($_.Free / 1GB, 1) } } -AutoSize
"Agente: $(if ($jaInstalado) { 'instalado' } else { 'ausente' })"

if ((Read-Host 'Continuar nesta máquina? [s/n]') -notmatch '^(s|sim|y|yes)$') {
    Write-Host 'Cancelado.'
    return
}

if (-not $jaInstalado) {
    if (-not $Token) {
        $seguro = Read-Host 'Scope Token do grupo' -AsSecureString
        $Token = [System.Net.NetworkCredential]::new('', $seguro).Password
    }
    if ([string]::IsNullOrWhiteSpace($Token)) { throw 'Token vazio.' }

    Write-Etapa "Instalando $Instalador"
    $processo = Start-Process msiexec.exe -Wait -PassThru -ArgumentList @(
        '/i', "`"$Instalador`"", '/qn', '/norestart', "SITE_TOKEN=$Token"
    )
    # 3010 = instalado, mas pede reinicialização
    if ($processo.ExitCode -notin 0, 3010) { throw "msiexec terminou com código $($processo.ExitCode)." }
}

Write-Etapa "Aguardando o registro inicial ($EsperaRegistroSegundos s)"
Start-Sleep -Seconds $EsperaRegistroSegundos

Write-Etapa 'Validação'
Get-Service -Name $NomeServico | Format-Table Name, Status, StartType -AutoSize
$sentinelctl = Get-ChildItem 'C:\Program Files\SentinelOne\Sentinel Agent*\SentinelCtl.exe' -ErrorAction SilentlyContinue |
    Select-Object -First 1
if ($sentinelctl) { & $sentinelctl.FullName status }

Write-Host "`nConfira se o serviço está Running e o agente Healthy no console do SentinelOne."
