#!/usr/bin/env bash
# Instala o Docker em várias VMs Ubuntu via SSH, rodando o instalar-docker-ubuntu.sh em cada uma.
# É a versão Linux do instalar-docker-ubuntu-remoto.ps1. O sudo pede a senha no console de cada VM.
#
# Uso: ./instalar-docker-ubuntu-remoto.sh [-u usuario] [ip ip ...]    (sem IPs, eles são perguntados)

set -uo pipefail

SCRIPT="$(dirname "${BASH_SOURCE[0]}")/instalar-docker-ubuntu.sh"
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

[[ -f $SCRIPT ]] || erro "não encontrei $SCRIPT."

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

resumo=()
for ip in "${hosts[@]}"; do
    alvo="$USUARIO@$ip"
    echo
    echo "===== $ip ====="

    if ! scp "${SSH_OPTS[@]}" "$SCRIPT" "$alvo:/tmp/instalar-docker-ubuntu.sh"; then
        resumo+=("$ip  Falha no scp")
        continue
    fi

    if ssh -t "${SSH_OPTS[@]}" "$alvo" 'bash /tmp/instalar-docker-ubuntu.sh; status=$?; rm -f /tmp/instalar-docker-ubuntu.sh; exit $status'; then
        resumo+=("$ip  Docker instalado")
    else
        resumo+=("$ip  Falha na instalação")
    fi
done

echo
echo "===== RESUMO ====="
printf '%s\n' "${resumo[@]}"
