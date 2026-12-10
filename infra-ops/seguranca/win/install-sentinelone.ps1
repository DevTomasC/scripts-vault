<#
.SYNOPSIS
  Instala o agente SentinelOne (Ubuntu, .deb) em varias VMs, seguindo o guia GEIS.
.NOTES
  Rode no PowerShell do Windows (onde existe o caminho U:\TI).
  Para cada host: coleta previa (somente leitura), confirmacao do operador,
  copia do .deb, instalacao, registro do token, inicio e validacao.
  O sudo pede a senha no console de cada host.
#>

param(
    # IPs das VMs (ex.: -Hosts 10.0.0.1,10.0.0.2). Se omitido, o script pergunta.
    [string[]]$Hosts
)

$ErrorActionPreference = 'Continue'

$Hosts = @(if ($Hosts) { $Hosts } else { Read-Host "IPs das VMs, separados por virgula ou espaco" })
$Hosts = @($Hosts -split "[,;\s]+" | Where-Object { $_ })

if (-not $Hosts) { throw "Nenhum IP informado." }
$invalidos = $Hosts | Where-Object { -not ($_ -as [System.Net.IPAddress]) -or $_ -notmatch "^(\d{1,3}\.){3}\d{1,3}$" }
if ($invalidos) { throw "IP invalido: $($invalidos -join ', ')" }

$User    = 'administrator'
$Deb     = 'SentinelAgent_linux_x86_64_v26_3_1_10.deb'
$Source  = "U:\TI\16. SENTINELONE\$Deb"
$SshOpts = @('-o', 'ConnectTimeout=10')

if (-not (Test-Path -LiteralPath $Source)) { throw "Instalador nao encontrado: $Source" }

$secure = Read-Host 'Scope Token do grupo' -AsSecureString
$Token  = [System.Net.NetworkCredential]::new('', $secure).Password
if ([string]::IsNullOrWhiteSpace($Token)) { throw 'Token vazio.' }

$LogDir = Join-Path $PSScriptRoot ('logs_sentinel_' + (Get-Date -Format 'yyyyMMdd_HHmm'))
New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
Start-Transcript -Path (Join-Path $LogDir 'transcript.txt') | Out-Null

$Results = [System.Collections.Generic.List[object]]::new()

function Add-Result($ip, $status) {
    $script:Results.Add([pscustomobject]@{ Host = $ip; Status = $status })
    Write-Host "[$ip] $status" -ForegroundColor Yellow
}

foreach ($ip in $Hosts) {
    $target = "$User@$ip"
    Write-Host "`n===== $ip =====" -ForegroundColor Cyan

    # 1. Coleta previa (somente leitura, sem sudo)
    $preCmd = '. /etc/os-release; uname -m; echo OS=$ID $VERSION_ID; command -v dpkg >/dev/null 2>&1 && echo DEB=sim || echo DEB=nao; test -x /opt/sentinelone/bin/sentinelctl && echo AGENTE=instalado || echo AGENTE=ausente; df -h / /tmp; free -h; systemctl --failed --no-pager; systemctl list-units --type=service --state=running --no-pager'
    $pre = (ssh @SshOpts $target $preCmd 2>&1) | Out-String
    if ($LASTEXITCODE -ne 0) { Add-Result $ip 'Falha de SSH na coleta previa'; continue }
    $pre | Set-Content -Path (Join-Path $LogDir "$ip-pre.txt")
    Write-Host $pre

    if ($pre -notmatch 'x86_64' -or $pre -notmatch 'DEB=sim') { Add-Result $ip 'Ignorado: nao e x86_64 com dpkg'; continue }
    if ($pre -match 'AGENTE=instalado') { Add-Result $ip 'Ignorado: agente ja instalado'; continue }

    # 2. Confirmacao do operador antes de alterar a VM
    $ok = Read-Host "Instalar em $ip? (s/n)"
    if ($ok -notmatch '^[sS]$') { Add-Result $ip 'Pulado pelo operador'; continue }

    # 3. Copiar o instalador para /tmp
    scp @SshOpts $Source "$($target):/tmp/"
    if ($LASTEXITCODE -ne 0) { Add-Result $ip 'Falha no scp'; continue }

    # 4. Instalar e registrar (pede a senha do sudo no console)
    $installCmd = "cd /tmp && test -f $Deb && (sudo dpkg -i $Deb || sudo apt-get install -f -y) && sudo /opt/sentinelone/bin/sentinelctl management token set '$Token' && sudo /opt/sentinelone/bin/sentinelctl control start"
    ssh -t @SshOpts $target $installCmd
    if ($LASTEXITCODE -ne 0) { Add-Result $ip 'Falha na instalacao ou no registro'; continue }

    # 5. Aguardar o registro inicial e validar
    Start-Sleep -Seconds 30
    $validateCmd = 'sudo /opt/sentinelone/bin/sentinelctl control status; sudo /opt/sentinelone/bin/sentinelctl management status; systemctl --failed --no-pager; free -h; (sudo docker ps 2>/dev/null || echo Docker nao instalado)'
    ssh -t @SshOpts $target $validateCmd
    Add-Result $ip 'Instalacao concluida: confira Healthy e Connectivity On na saida acima'
}

Write-Host "`n===== RESUMO =====" -ForegroundColor Green
$Results | Format-Table -AutoSize
$Results | Export-Csv -Path (Join-Path $LogDir 'resumo.csv') -NoTypeInformation -Encoding UTF8
Stop-Transcript | Out-Null
