#!/usr/bin/env bash
# Sincroniza todos os repositórios git de uma pasta, nesta máquina.
# Só puxa quando é seguro: repositório limpo e atualização em fast-forward.
# O sincronizar-repos.sh envia este arquivo por SSH para cada máquina.
#
# Uso: ./sincronizar-repos-local.sh [--so-status] [-p pasta]    (padrão: ~/projects)

set -uo pipefail

PASTA="$HOME/projects"
SO_STATUS=0

while [[ $# -gt 0 ]]; do
    case $1 in
        --so-status) SO_STATUS=1 ;;
        -p) PASTA=${2:?informe a pasta depois de -p}; shift ;;
        *) echo "Opção desconhecida: $1" >&2; exit 1 ;;
    esac
    shift
done

[[ -d $PASTA ]] || { echo "Pasta não encontrada: $PASTA" >&2; exit 1; }

# Devolve a situação do repositório em $1 (e puxa, se for seguro).
sincronizar() {
    local repo=$1 atras adiante

    git -C "$repo" fetch --quiet 2> /dev/null || { echo "falha no fetch"; return; }

    if ! git -C "$repo" rev-parse --abbrev-ref '@{u}' > /dev/null 2>&1; then
        echo "sem upstream"
        return
    fi

    read -r atras adiante < <(git -C "$repo" rev-list --left-right --count '@{u}...HEAD')

    if [[ -n $(git -C "$repo" status --porcelain) ]]; then
        echo "alterações locais (${atras} atrás, ${adiante} à frente), pulado"
    elif ((atras > 0 && adiante > 0)); then
        echo "divergiu (${atras} atrás, ${adiante} à frente), precisa de merge"
    elif ((adiante > 0)); then
        echo "${adiante} commit(s) não enviado(s)"
    elif ((atras == 0)); then
        echo "atualizado"
    elif ((SO_STATUS)); then
        echo "${atras} commit(s) atrás"
    elif git -C "$repo" pull --ff-only --quiet 2> /dev/null; then
        echo "puxado (${atras} commit(s))"
    else
        echo "falha no pull"
    fi
}

encontrou=0
printf '%-28s %-20s %s\n' REPOSITÓRIO BRANCH SITUAÇÃO

for repo in "$PASTA"/*/; do
    [[ -d $repo/.git ]] || continue
    encontrou=1
    branch=$(git -C "$repo" rev-parse --abbrev-ref HEAD 2> /dev/null)
    printf '%-28s %-20s %s\n' "$(basename "$repo")" "$branch" "$(sincronizar "$repo")"
done

((encontrou)) || echo "Nenhum repositório git em $PASTA"
