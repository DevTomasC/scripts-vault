<#
.SYNOPSIS
    Instala o Docker em VMs Ubuntu via SSH, rodando o instalar-docker-ubuntu.sh em cada uma.

.PARAMETER Hosts
    IPs das VMs (ex.: -Hosts 10.0.0.1,10.0.0.2). Se omitido, o script pergunta.

.PARAMETER User
    Usuário SSH nas VMs (precisa de sudo). Ele entra no grupo docker.

.NOTES
    Precisa de ssh e scp no Windows. O sudo pede a senha no console de cada VM.
#>
param(
    [string[]]$Hosts,
    [string]$User = 'administrator'
)

$ErrorActionPreference = 'Continue'

$Script  = Join-Path $PSScriptRoot '..\instalar-docker-ubuntu.sh'
$SshOpts = @('-o', 'ConnectTimeout=10')

if (-not (Test-Path -LiteralPath $Script)) { throw "Script nao encontrado: $Script" }

if (-not $Hosts) { $Hosts = Read-Host 'IPs das VMs, separados por virgula ou espaco' }
$Hosts = @($Hosts -split '[,;\s]+' | Where-Object { $_ })

if (-not $Hosts) { throw 'Nenhum IP informado.' }
$invalidos = $Hosts | Where-Object { -not ($_ -as [System.Net.IPAddress]) -or $_ -notmatch '^(\d{1,3}\.){3}\d{1,3}$' }
if ($invalidos) { throw "IP invalido: $($invalidos -join ', ')" }

$resultados = foreach ($ip in $Hosts) {
    $alvo = "$User@$ip"
    Write-Host "`n===== $ip =====" -ForegroundColor Cyan

    # O .sh vai com fim de linha LF, senao o bash na VM reclama de \r.
    $conteudo = (Get-Content -LiteralPath $Script -Raw) -replace "`r`n", "`n"
    $temp = Join-Path ([IO.Path]::GetTempPath()) 'instalar-docker-ubuntu.sh'
    [IO.File]::WriteAllText($temp, $conteudo, (New-Object Text.UTF8Encoding($false)))

    scp @SshOpts $temp "$($alvo):/tmp/instalar-docker-ubuntu.sh"
    if ($LASTEXITCODE -ne 0) {
        [pscustomobject]@{ Host = $ip; Status = 'Falha no scp' }
        continue
    }

    ssh -t @SshOpts $alvo 'bash /tmp/instalar-docker-ubuntu.sh; status=$?; rm -f /tmp/instalar-docker-ubuntu.sh; exit $status'
    $status = if ($LASTEXITCODE -eq 0) { 'Docker instalado' } else { 'Falha na instalacao' }
    [pscustomobject]@{ Host = $ip; Status = $status }
}

Write-Host "`n===== RESUMO =====" -ForegroundColor Green
$resultados | Format-Table -AutoSize
