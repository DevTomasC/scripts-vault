#!/usr/bin/env bash
# Diagnóstico de rede: interfaces, rotas, DNS, latência e portas básicas.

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

HOST_TESTE="google.com"

ping_gateway() {
    local gateway
    gateway=$(ip route | awk '/^default/ {print $3; exit}')

    if [[ -z $gateway ]]; then
        echo "Nenhum gateway padrão encontrado."
        return 1
    fi
    ping -c 4 "$gateway"
}

testar_portas() {
    local porta
    for porta in 80 443; do
        if timeout 3 bash -c "exec 3<>/dev/tcp/$HOST_TESTE/$porta" 2> /dev/null; then
            echo "$HOST_TESTE:$porta aberta"
        else
            echo "$HOST_TESTE:$porta sem resposta"
        fi
    done
}

iniciar_relatorio relatorio-rede.txt "Teste de rede (Linux)"

secao "Interfaces" ip -br addr
secao "Rotas" ip route
secao "DNS" cat /etc/resolv.conf
secao "Ping no gateway" ping_gateway
secao "Ping em 8.8.8.8 (internet sem DNS)" ping -c 4 8.8.8.8
secao "Ping em $HOST_TESTE (internet com DNS)" ping -c 4 "$HOST_TESTE"
secao "Traceroute" traceroute -m 15 "$HOST_TESTE"
secao "Portas HTTP/HTTPS" testar_portas
secao "Estatísticas das interfaces" ip -s link

finalizar_relatorio
