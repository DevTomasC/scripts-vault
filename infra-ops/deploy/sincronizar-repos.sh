#!/usr/bin/env bash
# Sincroniza os repositórios git de várias máquinas via SSH.
# Para cada IP, roda o sincronizar-repos-local.sh lá (git fetch + pull --ff-only
# só em repositórios limpos) e mostra a situação de cada repositório.
#
# Uso: ./sincronizar-repos.sh [--so-status] [-u usuario] [-p pasta_remota] [ip ip ...]
#      Sem IPs, eles são perguntados. --so-status só informa, não puxa nada.

set -uo pipefail

LOCAL="$(dirname "${BASH_SOURCE[0]}")/sincronizar-repos-local.sh"
USUARIO=administrator
SSH_OPTS=(-o ConnectTimeout=10)
args_remotos=()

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

[[ -f $LOCAL ]] || erro "não encontrei $LOCAL."

hosts=()
while [[ $# -gt 0 ]]; do
    case $1 in
        --so-status) args_remotos+=(--so-status) ;;
        -u) USUARIO=${2:?informe o usuário depois de -u}; shift ;;
        -p) args_remotos+=(-p "${2:?informe a pasta depois de -p}"); shift ;;
        *) hosts+=("$1") ;;
    esac
    shift
done

if [[ ${#hosts[@]} -eq 0 ]]; then
    read -r -p "IPs das máquinas, separados por espaço ou vírgula: " entrada
    read -r -a hosts <<< "${entrada//,/ }"
fi
[[ ${#hosts[@]} -gt 0 ]] || erro "nenhum IP informado."

for ip in "${hosts[@]}"; do
    ip_valido "$ip" || erro "IP inválido: $ip"
done

# Os argumentos vão escapados para o shell remoto.
printf -v argumentos '%q ' "${args_remotos[@]}"

for ip in "${hosts[@]}"; do
    echo
    echo "===== $ip ====="
    ssh "${SSH_OPTS[@]}" "$USUARIO@$ip" "bash -s -- $argumentos" < "$LOCAL" || echo "Falha ao conectar ou executar em $ip"
done
