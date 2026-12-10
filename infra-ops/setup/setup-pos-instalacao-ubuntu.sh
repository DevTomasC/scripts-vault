#!/usr/bin/env bash
# Configuração inicial de uma máquina Ubuntu recém-instalada (servidor ou desktop).
# Atualiza o sistema, instala ferramentas básicas, ajusta hora e idioma,
# liga o firewall liberando o SSH e ativa as atualizações de segurança automáticas.
# Pode ser rodado de novo sem problema: cada etapa verifica o que já está feito.
#
# Uso: ./setup-pos-instalacao-ubuntu.sh [fuso_horario]    (padrão: America/Sao_Paulo)

set -euo pipefail

FUSO=${1:-America/Sao_Paulo}
IDIOMA=pt_BR.UTF-8

PACOTES=(
    build-essential
    curl
    wget
    git
    vim
    tmux
    htop
    ncdu
    tree
    jq
    unzip
    zip
    net-tools
    dnsutils
    openssh-server
    ufw
    unattended-upgrades
)

erro() {
    echo "ERRO: $*" >&2
    exit 1
}

etapa() {
    echo
    echo "[+] $*"
}

confirmar() {
    local resposta
    read -r -p "$1 [s/n] " resposta
    [[ ${resposta,,} =~ ^(s|sim|y|yes)$ ]]
}

[[ $EUID -ne 0 ]] || erro "rode como usuário comum com sudo."

[[ -r /etc/os-release ]] || erro "/etc/os-release não encontrado: isto não parece um Linux."
. /etc/os-release
[[ $ID == ubuntu ]] || erro "este script é para Ubuntu (detectado: $ID)."

etapa "Atualizando o sistema"
sudo apt update
sudo DEBIAN_FRONTEND=noninteractive apt upgrade -y

etapa "Instalando ferramentas básicas"
sudo DEBIAN_FRONTEND=noninteractive apt install -y "${PACOTES[@]}"

etapa "Hora e fuso ($FUSO)"
sudo timedatectl set-timezone "$FUSO"
sudo timedatectl set-ntp true

etapa "Idioma ($IDIOMA)"
sudo locale-gen "$IDIOMA"
sudo update-locale LANG="$IDIOMA"

etapa "SSH"
sudo systemctl enable --now ssh

etapa "Atualizações de segurança automáticas"
echo 'APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";' | sudo tee /etc/apt/apt.conf.d/20auto-upgrades > /dev/null

etapa "Firewall (ufw)"
# O SSH é liberado antes de ligar o firewall, senão uma sessão remota cairia.
sudo ufw allow OpenSSH
if confirmar "Ligar o firewall agora?"; then
    sudo ufw --force enable
else
    echo "Firewall configurado, mas desligado. Para ligar: sudo ufw enable"
fi

etapa "Limpeza"
sudo apt autoremove -y
sudo apt clean

echo
echo "Máquina pronta. Se o kernel foi atualizado, reinicie: sudo reboot"
[[ ! -f /var/run/reboot-required ]] || echo "(o sistema está pedindo reinicialização)"
echo "Para instalar o Docker: ./instalar-docker-ubuntu.sh"
