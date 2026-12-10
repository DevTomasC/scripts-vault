#!/usr/bin/env bash
# Coleta informações de hardware, discos e drivers e salva em um relatório.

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

iniciar_relatorio relatorio-varredura.txt "Varredura do sistema (Linux)"

secao "Sistema operacional" uname -a
secao "Distribuição" cat /etc/os-release
secao "CPU" lscpu
secao "Memória" free -h
secao "Swap" swapon --show
secao "Discos e partições" lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT
secao "Uso de disco" df -h
secao "Erros do kernel" dmesg --level=err,crit,alert,emerg
secao "Dispositivos PCI" lspci -k
secao "Dispositivos USB" lsusb
secao "Módulos carregados" lsmod

finalizar_relatorio
