#!/usr/bin/env bash
# Checagem básica de segurança: processos, serviços, conexões, SUID/SGID e ClamAV.
# Rode como root para obter o resultado completo.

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

processos_por_cpu() {
    ps aux --sort=-%cpu | head -n 30
}

arquivos_de_inicializacao() {
    ls -lah /etc/rc*.d/ /etc/systemd/system/*.wants
}

arquivos_suid_sgid() {
    find / -xdev \( -perm -4000 -o -perm -2000 \) -type f
}

iniciar_relatorio relatorio-seguranca.txt "Verificação básica de segurança (Linux)"

secao "Sistema" uname -a
secao "Processos (top 30 por CPU)" processos_por_cpu
secao "Serviços em execução" systemctl list-units --type=service --state=running
secao "Inicialização" arquivos_de_inicializacao
secao "Conexões de rede" ss -tulpn
secao "Arquivos SUID/SGID" arquivos_suid_sgid
secao "Erros recentes no journal" journalctl -p err..alert --no-pager
# Varre o sistema inteiro, então pode levar bastante tempo.
secao "ClamAV" clamscan -r / --infected --no-summary

finalizar_relatorio
