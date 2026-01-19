#!/bin/bash

REPORT="$(pwd)/duplicados_report.txt"
BASEDIR="/"

clear
echo "============================================"
echo " VERIFICADOR DE ARQUIVOS DUPLICADOS (LINUX)"
echo "============================================"
echo

cat <<EOF > "$REPORT"
============================================
 RELATORIO DE ARQUIVOS DUPLICADOS
============================================
Data: $(date)
Autor: DevTomasC
GitHub: https://github.com/DevTomasC

EOF

echo "[+] Gerando hashes dos arquivos (pode demorar)..."

TMP_HASHES="$(mktemp)"

# gera hash + caminho (ignora erros de permissão)
find "$BASEDIR" -type f -exec sha256sum {} \; 2>/dev/null > "$TMP_HASHES"

echo "[+] Identificando arquivos duplicados..."

# agrupa por hash e mostra apenas duplicados
awk '
{
    hash[$1] = hash[$1] ? hash[$1] "\n" substr($0, index($0,$2)) : substr($0, index($0,$2))
    count[$1]++
}
END {
    for (h in count) {
        if (count[h] > 1) {
            print "--------------------------------------------"
            print "Arquivos duplicados encontram-se em:"
            print hash[h]
            print ""
        }
    }
}
' "$TMP_HASHES" >> "$REPORT"

rm -f "$TMP_HASHES"

cat <<EOF >> "$REPORT"
============================================
FIM DO RELATORIO
============================================
EOF

echo
echo "Verificacao concluida."
echo "Relatorio gerado em:"
echo "$REPORT"
