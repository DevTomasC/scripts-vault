#!/usr/bin/env bash
# Instala o agente SentinelOne (Ubuntu, .deb) em várias VMs via SSH.
# É a versão Linux do install-sentinelone.ps1: para cada VM faz a coleta prévia
# (somente leitura), pede confirmação, copia o .deb e roda o configurar-sentinelone.sh.
# O sudo pede a senha no console de cada VM.
#
# Uso: ./install-sentinelone.sh <instalador.deb> [-u usuario] [ip ip ...]
#      Sem IPs, eles são perguntados. O token é pedido sem eco.

set -uo pipefail

AQUI=$(dirname "${BASH_SOURCE[0]}")
CONFIGURAR="$AQUI/configurar-sentinelone.sh"
USUARIO=administrator
SSH_OPTS=(-o ConnectTimeout=10)

erro() {
    echo "ERRO: $*" >&2
    exit 1
}

ip_valido() {
    local octeto
    [[ $1 =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || return 1
    for octeto in ${1//./ }; do
        ((octeto <= 255)) || return 1
    done
}

[[ -f ${1:-} ]] || erro "uso: $0 <instalador.deb> [-u usuario] [ip ip ...]"
deb=$1
shift
[[ -f $CONFIGURAR ]] || erro "não encontrei $CONFIGURAR."

if [[ ${1:-} == -u ]]; then
    USUARIO=${2:?informe o usuário depois de -u}
    shift 2
fi

hosts=("$@")
if [[ ${#hosts[@]} -eq 0 ]]; then
    read -r -p "IPs das VMs, separados por espaço ou vírgula: " entrada
    read -r -a hosts <<< "${entrada//,/ }"
fi
[[ ${#hosts[@]} -gt 0 ]] || erro "nenhum IP informado."

for ip in "${hosts[@]}"; do
    ip_valido "$ip" || erro "IP inválido: $ip"
done

read -r -s -p "Scope Token do grupo: " token
echo
[[ -n $token ]] || erro "token vazio."

resumo=()
registrar() {
    resumo+=("$1  $2")
    echo "[$1] $2"
}

for ip in "${hosts[@]}"; do
    alvo="$USUARIO@$ip"
    echo
    echo "===== $ip ====="

    if ! previa=$(ssh "${SSH_OPTS[@]}" "$alvo" '. /etc/os-release; echo "OS=$ID $VERSION_ID"; uname -m; command -v dpkg > /dev/null && echo DEB=sim || echo DEB=nao; test -x /opt/sentinelone/bin/sentinelctl && echo AGENTE=instalado || echo AGENTE=ausente; df -h / /tmp; free -h' 2>&1); then
        registrar "$ip" "Falha de SSH na coleta prévia"
        continue
    fi
    echo "$previa"

    if [[ $previa != *x86_64* || $previa != *DEB=sim* ]]; then
        registrar "$ip" "Ignorado: não é x86_64 com dpkg"
        continue
    fi
    if [[ $previa == *AGENTE=instalado* ]]; then
        registrar "$ip" "Ignorado: agente já instalado"
        continue
    fi

    read -r -p "Instalar em $ip? [s/n] " resposta
    if [[ ! ${resposta,,} =~ ^(s|sim|y|yes)$ ]]; then
        registrar "$ip" "Pulado pelo operador"
        continue
    fi

    nome_deb=$(basename "$deb")
    if ! scp "${SSH_OPTS[@]}" "$deb" "$CONFIGURAR" "$alvo:/tmp/"; then
        registrar "$ip" "Falha no scp"
        continue
    fi

    # O script remoto pergunta "Continuar?", o que já foi respondido aqui.
    if ssh -t "${SSH_OPTS[@]}" "$alvo" "echo s | bash /tmp/configurar-sentinelone.sh /tmp/$(printf '%q' "$nome_deb") $(printf '%q' "$token")"; then
        registrar "$ip" "Instalação concluída: confira Healthy e Connectivity On na saída acima"
    else
        registrar "$ip" "Falha na instalação ou no registro"
    fi
done

echo
echo "===== RESUMO ====="
printf '%s\n' "${resumo[@]}"
