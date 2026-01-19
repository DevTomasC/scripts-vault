#!/bin/bash

REPORT="$(pwd)/virus_scan_report.txt"

clear
echo "============================================"
echo " VERIFICACAO BASICA DE SEGURANCA - LINUX"
echo "============================================"
echo

cat <<EOF > "$REPORT"
============================================
 RELATORIO DE VERIFICACAO DE SEGURANCA
============================================
Data: $(date)
Autor: DevTomasC
GitHub: https://github.com/DevTomasC

EOF

echo "[+] Informacoes do sistema..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[SISTEMA]
EOF
uname -a >> "$REPORT"
cat /etc/os-release >> "$REPORT" 2>/dev/null
echo >> "$REPORT"

echo "[+] Processos em execucao..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[PROCESSOS EM EXECUCAO]
EOF
ps aux --sort=-%cpu | head -n 30 >> "$REPORT"
echo >> "$REPORT"

echo "[+] Servicos suspeitos (ativos)..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[SERVICOS ATIVOS]
EOF
systemctl list-units --type=service --state=running >> "$REPORT" 2>/dev/null
echo >> "$REPORT"

echo "[+] Programas de inicializacao..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[STARTUP]
EOF
ls -lah /etc/rc*.d/ /etc/systemd/system/*.wants 2>/dev/null >> "$REPORT"
echo >> "$REPORT"

echo "[+] Conexoes de rede ativas..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[CONEXOES DE REDE]
EOF
ss -tulpn >> "$REPORT"
echo >> "$REPORT"

echo "[+] Verificando arquivos SUID/SGID..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[ARQUIVOS SUID / SGID]
EOF
find / -xdev \( -perm -4000 -o -perm -2000 \) -type f 2>/dev/null >> "$REPORT"
echo >> "$REPORT"

echo "[+] Verificando logs por erros criticos..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[LOGS CRITICOS]
EOF
journalctl -p err..alert --no-pager >> "$REPORT" 2>/dev/null
echo >> "$REPORT"

echo "[+] ClamAV (se instalado)..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[CLAMAV]
EOF
if command -v clamscan >/dev/null 2>&1; then
    clamscan -r / --infected --no-summary 2>/dev/null >> "$REPORT"
else
    echo "ClamAV nao instalado." >> "$REPORT"
fi
echo >> "$REPORT"

cat <<EOF >> "$REPORT"
============================================
FIM DO RELATORIO
============================================
EOF

echo
echo "Verificacao concluida."
echo "Relatorio gerado em:"
