#!/usr/bin/env bash
# Deploy de um projeto com Docker Compose: git pull, rebuild, sobe e espera ficar saudável.
# Rode de dentro da pasta do projeto ou passe o caminho dele.
#
# Uso: ./deploy-compose.sh [pasta_do_projeto]
# Variáveis opcionais: COMPOSE_FILE, ENV_FILE, ESPERA_SEGUNDOS, LINHAS_DE_LOG

set -euo pipefail

PASTA=${1:-.}
COMPOSE_FILE=${COMPOSE_FILE:-docker-compose.server.yml}
ENV_FILE=${ENV_FILE:-backend/.env}
ESPERA_SEGUNDOS=${ESPERA_SEGUNDOS:-180}
LINHAS_DE_LOG=${LINHAS_DE_LOG:-50}

erro() {
    echo "ERRO: $*" >&2
    exit 1
}

cd "$PASTA" || erro "pasta não encontrada: $PASTA"

[[ -f $COMPOSE_FILE ]] || erro "arquivo compose não encontrado: $PASTA/$COMPOSE_FILE"
[[ -f $ENV_FILE ]] || erro "arquivo de ambiente não encontrado: $PASTA/$ENV_FILE"

compose() {
    docker compose -f "$COMPOSE_FILE" --env-file "$ENV_FILE" "$@"
}

echo "[+] Atualizando o código"
git pull

echo "[+] Subindo os containers (espera até ${ESPERA_SEGUNDOS}s)"
compose up -d --build --wait --wait-timeout "$ESPERA_SEGUNDOS"

echo "[+] Últimos logs"
compose logs --tail="$LINHAS_DE_LOG"
