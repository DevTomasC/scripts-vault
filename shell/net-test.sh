```sh
#!/bin/bash

REPORT="$(pwd)/network_report.txt"

clear
echo "============================================"
echo " TESTE GLOBAL DE REDE (LINUX)"
echo " - Detecta interfaces de rede"
echo " - Verifica IP, gateway e DNS"
echo " - Testa conectividade local e internet"
echo " - Testa latência e perda de pacotes"
echo " - Verifica portas básicas"
echo
echo " Autor: DevTomasC"
echo " GitHub: https://github.com/DevTomasC"
echo "============================================"
echo

cat <<EOF > "$REPORT"
============================================
 RELATORIO DE SAUDE DA REDE
============================================
Data: $(date)
Autor: DevTomasC
GitHub: https://github.com/DevTomasC

EOF

echo "[+] Interfaces de rede..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[INTERFACES DE REDE]
EOF
ip -br addr >> "$REPORT"
echo >> "$REPORT"

echo "[+] Rotas e gateway..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[ROTAS / GATEWAY]
EOF
ip route >> "$REPORT"
echo >> "$REPORT"

echo "[+] Configuração DNS..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[DNS]
EOF
cat /etc/resolv.conf >> "$REPORT"
echo >> "$REPORT"

echo "[+] Teste de conectividade local (gateway)..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[TESTE GATEWAY]
EOF
GATEWAY=$(ip route | awk '/default/ {print $3}')
ping -c 4 "$GATEWAY" >> "$REPORT" 2>&1
echo >> "$REPORT"

echo "[+] Teste de conectividade externa (8.8.8.8)..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[TESTE INTERNET - IP]
EOF
ping -c 4 8.8.8.8 >> "$REPORT" 2>&1
echo >> "$REPORT"

echo "[+] Teste de resolução DNS..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[TESTE DNS]
EOF
ping -c 4 google.com >> "$REPORT" 2>&1
echo >> "$REPORT"

echo "[+] Latência e rota (traceroute)..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[TRACEROUTE]
EOF
traceroute -m 15 google.com >> "$REPORT" 2>&1
echo >> "$REPORT"

echo "[+] Portas básicas (HTTP/HTTPS)..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[TESTE DE PORTAS]
EOF
nc -zv google.com 80 >> "$REPORT" 2>&1
nc -zv google.com 443 >> "$REPORT" 2>&1
echo >> "$REPORT"

echo "[+] Estatísticas de interface..."
cat <<EOF >> "$REPORT"
--------------------------------------------
[ESTATISTICAS DE INTERFACE]
EOF
ip -s link >> "$REPORT"
echo >> "$REPORT"

cat <<EOF >> "$REPORT"
============================================
FIM DO RELATORIO
============================================
EOF

echo
echo "Testes de rede finalizados."
echo "Relatorio gerado em:"
echo "$REPORT"
```
