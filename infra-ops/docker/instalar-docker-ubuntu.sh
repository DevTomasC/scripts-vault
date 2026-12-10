#!/usr/bin/env bash
# Instala o Docker Engine (repositório oficial) no Ubuntu, com o plugin do Compose.
# Rode como usuário comum com sudo; o usuário é adicionado ao grupo docker.
#
# Uso: ./instalar-docker-ubuntu.sh

set -euo pipefail

CHAVE=/etc/apt/keyrings/docker.asc
REPOSITORIO=/etc/apt/sources.list.d/docker.sources

erro() {
    echo "ERRO: $*" >&2
    exit 1
}

etapa() {
    echo
    echo "[+] $*"
}

[[ $EUID -ne 0 ]] || erro "rode como usuário comum (o grupo docker é dado a \$USER, não ao root)."

[[ -r /etc/os-release ]] || erro "/etc/os-release não encontrado: isto não parece um Linux."
. /etc/os-release
[[ $ID == ubuntu ]] || erro "este script é para Ubuntu (detectado: $ID)."
codinome=${UBUNTU_CODENAME:-$VERSION_CODENAME}

etapa "Dependências"
sudo apt update
sudo apt install -y ca-certificates curl

etapa "Chave e repositório oficial do Docker"
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o "$CHAVE"
sudo chmod a+r "$CHAVE"

sudo tee "$REPOSITORIO" > /dev/null <<REPO
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $codinome
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: $CHAVE
REPO

etapa "Instalando o Docker"
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo systemctl enable --now docker

etapa "Adicionando $USER ao grupo docker"
sudo groupadd -f docker
sudo usermod -aG docker "$USER"

etapa "Teste"
# sg aplica o grupo novo só neste comando, sem precisar sair da sessão.
sg docker -c 'docker run --rm hello-world && docker compose version'

echo
echo "Docker instalado. Saia e entre de novo (ou rode 'newgrp docker') para usar sem sudo."
