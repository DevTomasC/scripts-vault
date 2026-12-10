#!/usr/bin/env bash
# Para e desativa serviços do Ubuntu que a maioria das máquinas não usa
# (impressão, Bluetooth, descoberta de rede, relatório de erros...).
# Só mexe nos que existem na máquina e mostra a lista antes de pedir confirmação.
# Para desfazer: sudo systemctl enable --now <serviço>
#
# Uso: ./desativar-servicos-inuteis.sh

set -uo pipefail

SERVICOS=(
    avahi-daemon
    bluetooth
    cups
    cups-browsed
    ModemManager
    apport
    whoopsie
    kerneloops
)

erro() {
    echo "ERRO: $*" >&2
    exit 1
}

[[ $EUID -ne 0 ]] || erro "rode como usuário comum com sudo."
command -v systemctl > /dev/null || erro "systemctl não encontrado."

instalados=()
for servico in "${SERVICOS[@]}"; do
    if systemctl list-unit-files "$servico.service" --no-legend 2> /dev/null | grep -q "$servico"; then
        instalados+=("$servico")
    fi
done

if [[ ${#instalados[@]} -eq 0 ]]; then
    echo "Nenhum dos serviços da lista está instalado."
    exit 0
fi

echo "Serviços que serão desativados:"
printf '  - %s\n' "${instalados[@]}"
echo
read -r -p "Continuar? [s/n] " resposta
[[ ${resposta,,} =~ ^(s|sim|y|yes)$ ]] || { echo "Cancelado."; exit 0; }

for servico in "${instalados[@]}"; do
    echo "Desativando $servico"
    sudo systemctl disable --now "$servico.service" 2> /dev/null || sudo systemctl mask "$servico.service"
done

echo
echo "Concluído."
