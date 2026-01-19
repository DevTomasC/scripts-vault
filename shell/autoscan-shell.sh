#!/bin/bash

REPORT="$(pwd)/scan_report.txt"

clear
echo "============================================"
echo " AUTO SCAN GLOBAL DO SISTEMA (LINUX)"
echo "============================================"
echo

cat <<EOF > "$REPORT"
============================================
 RELATORIO DE SAUDE DO SISTEMA
============================================
Data: $(date)
Autor: DevTomasC
GitHub: https://github.com/DevTomasC

EOF

echo "[+] Sistema operacional..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[SISTEMA OPERACIONAL]
EOF
uname -a >> "$REPORT"
cat /etc/os-release >> "$REPORT" 2>/dev/null
echo >> "$REPORT"

echo "[+] CPU e arquitetura..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[CPU E ARQUITETURA]
EOF
lscpu >> "$REPORT"
echo >> "$REPORT"

echo "[+] Memória física e swap..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[MEMORIA FISICA E SWAP]
EOF
free -h >> "$REPORT"
swapon --show >> "$REPORT" 2>/dev/null
echo >> "$REPORT"

echo "[+] Discos e partições..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[DISCOS E PARTICOES]
EOF
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT >> "$REPORT"
echo >> "$REPORT"

echo "[+] Uso de disco..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[USO DE DISCO]
EOF
df -h >> "$REPORT"
echo >> "$REPORT"

echo "[+] Erros críticos de hardware (kernel)..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[ERROS DE HARDWARE - KERNEL]
EOF
dmesg --level=err,crit,alert,emerg 2>/dev/null >> "$REPORT"
echo >> "$REPORT"

echo "[+] Dispositivos PCI..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[DISPOSITIVOS PCI]
EOF
lspci -k 2>/dev/null >> "$REPORT"
echo >> "$REPORT"

echo "[+] Dispositivos USB..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[DISPOSITIVOS USB]
EOF
lsusb 2>/dev/null >> "$REPORT"
echo >> "$REPORT"

echo "[+] Módulos/drivers carregados..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[MODULOS / DRIVERS CARREGADOS]
EOF
lsmod >> "$REPORT"
echo >> "$REPORT"

cat <<EOF >> "$REPORT"
============================================
FIM DO RELATORIO
============================================
EOF

echo
echo "Scan finalizado."
echo "Relatorio gerado em:"
echo "$REPORT"
