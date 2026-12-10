#!/usr/bin/env bash
# Instala e configura o agente SentinelOne nesta máquina (Ubuntu/Debian x86_64).
# É o passo a passo que o install-sentinelone.ps1 faz em cada VM, rodando localmente:
# coleta prévia, confirmação, instalação do .deb, registro do token, início e validação.
#
# Uso: ./configurar-sentinelone.sh <instalador.deb> [token]
#      Sem o token, ele é pedido sem eco. Se o agente já estiver instalado, o .deb é ignorado.

set -euo pipefail

SENTINELCTL=/opt/sentinelone/bin/sentinelctl
ESPERA_REGISTRO_SEGUNDOS=30

erro() {
    echo "ERRO: $*" >&2
    exit 1
}

etapa() {
    echo
    echo "[+] $*"
}

# Roda como root: direto se já for, senão via sudo (que pede a senha).
como_root() {
    if [[ $EUID -eq 0 ]]; then
        "$@"
    else
        sudo "$@"
    fi
}

coleta_previa() {
    . /etc/os-release
    echo "Sistema: $ID $VERSION_ID ($(uname -m))"
    df -h / /tmp
    free -h
    systemctl --failed --no-pager
}

validar() {
    como_root "$SENTINELCTL" control status
    como_root "$SENTINELCTL" management status
    systemctl --failed --no-pager
    free -h
}

deb=${1:-}
token=${2:-}

[[ $(uname -m) == x86_64 ]] || erro "só x86_64 é suportado (esta máquina é $(uname -m))."
command -v dpkg > /dev/null || erro "dpkg não encontrado: o instalador é um .deb."

etapa "Coleta prévia (somente leitura)"
coleta_previa

if [[ -x $SENTINELCTL ]]; then
    echo
    echo "Agente já instalado, pulando a instalação."
else
    [[ -f $deb ]] || erro "informe o caminho do instalador .deb (uso: $0 <instalador.deb> [token])."
fi

read -r -p "Continuar nesta máquina? [s/n] " resposta
[[ ${resposta,,} =~ ^(s|sim|y|yes)$ ]] || { echo "Cancelado."; exit 0; }

if [[ -z $token ]]; then
    read -r -s -p "Scope Token do grupo: " token
    echo
fi
[[ -n $token ]] || erro "token vazio."

if [[ ! -x $SENTINELCTL ]]; then
    etapa "Instalando $deb"
    como_root dpkg -i "$deb" || como_root apt-get install -f -y
fi

etapa "Registrando token"
como_root "$SENTINELCTL" management token set "$token"

etapa "Iniciando o agente"
como_root "$SENTINELCTL" control start

etapa "Aguardando o registro inicial (${ESPERA_REGISTRO_SEGUNDOS}s)"
sleep "$ESPERA_REGISTRO_SEGUNDOS"

etapa "Validação"
validar

echo
echo "Confira se aparece Healthy e Connectivity On."
