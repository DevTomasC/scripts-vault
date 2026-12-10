#!/usr/bin/env bash
# Reparo do Ubuntu/Debian: pacotes quebrados, verificação de integridade e fsck.
# Equivalente ao reparo.bat do Windows (DISM, SFC e chkdsk). Precisa de sudo.
#
# Uso: ./reparo.sh

set -uo pipefail

erro() {
    echo "ERRO: $*" >&2
    exit 1
}

etapa() {
    echo
    echo "[$1] $2"
}

confirmar() {
    local resposta
    read -r -p "$1 [s/n] " resposta
    [[ ${resposta,,} =~ ^(s|sim|y|yes)$ ]]
}

[[ $EUID -ne 0 ]] || erro "rode como usuário comum com sudo."
command -v apt-get > /dev/null || erro "este script é para sistemas com apt (Ubuntu/Debian)."

etapa "1/4" "Pacotes: terminando instalações interrompidas e corrigindo dependências"
sudo dpkg --configure -a
sudo apt-get update
sudo apt-get install -f -y

etapa "2/4" "Integridade dos arquivos dos pacotes (debsums)"
if command -v debsums > /dev/null; then
    sudo debsums -s || echo "Há arquivos alterados ou corrompidos (listados acima)."
else
    echo "debsums não instalado, pulando (sudo apt install debsums)."
fi

etapa "3/4" "Serviços com falha"
systemctl --failed --no-pager

etapa "4/4" "fsck agendado para o próximo boot"
sudo touch /forcefsck
echo "Criado /forcefsck: o sistema de arquivos será verificado na próxima inicialização."

echo
if confirmar "Reiniciar o PC agora?"; then
    sudo reboot
fi
