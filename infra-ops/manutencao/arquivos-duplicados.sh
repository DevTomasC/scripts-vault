#!/usr/bin/env bash
# Procura arquivos com o mesmo conteúdo (SHA-256) dentro de um diretório.
#
# Uso: ./arquivos-duplicados.sh [diretório]    (padrão: $HOME)

RELATORIO=""

# Cria o relatório no diretório atual e escreve o cabeçalho.
iniciar_relatorio() {
    RELATORIO="$PWD/$1"
    {
        echo "$2"
        echo "Data: $(date)"
        echo "Host: $(hostname)"
        echo
    } > "$RELATORIO"

    echo "$2"
    echo
}

# secao <título> <comando> [args...]: roda o comando e anexa a saída ao relatório.
secao() {
    local titulo=$1
    shift

    echo "[+] $titulo"
    {
        echo "--- $titulo ---"
        if command -v "$1" > /dev/null 2>&1; then
            "$@" 2>&1
        else
            echo "(comando '$1' não encontrado, seção ignorada)"
        fi
        echo
    } >> "$RELATORIO"
}

finalizar_relatorio() {
    echo
    echo "Relatório gerado em: $RELATORIO"
}

DIRETORIO=${1:-$HOME}

if [[ ! -d $DIRETORIO ]]; then
    echo "Diretório não encontrado: $DIRETORIO" >&2
    exit 1
fi

# Cada grupo de arquivos idênticos sai separado por uma linha em branco.
listar_duplicados() {
    find "$DIRETORIO" -xdev -type f -size +0 -exec sha256sum {} + 2> /dev/null \
        | sort \
        | uniq -w64 --all-repeated=separate
}

iniciar_relatorio relatorio-duplicados.txt "Arquivos duplicados em $DIRETORIO"

echo "Calculando hashes, pode demorar..."
secao "Duplicados (hash e caminho)" listar_duplicados

finalizar_relatorio
