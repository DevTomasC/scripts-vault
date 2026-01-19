import os
import subprocess
import platform
import psutil
from datetime import datetime

REPORT = "virus_check_report.txt"

def run(cmd):
    try:
        return subprocess.check_output(cmd, shell=True, stderr=subprocess.STDOUT, text=True)
    except subprocess.CalledProcessError as e:
        return e.output

with open(REPORT, "w", encoding="utf-8") as f:
    f.write("============================================\n")
    f.write(" RELATORIO DE VERIFICACAO BASICA DE SEGURANCA\n")
    f.write("============================================\n")
    f.write(f"Data: {datetime.now()}\n")
    f.write("Autor: DevTomasC\n")
    f.write("GitHub: https://github.com/DevTomasC\n\n")

    f.write("[SISTEMA]\n")
    f.write(platform.platform() + "\n\n")

    f.write("[PROCESSOS EM EXECUCAO - TOP CPU]\n")
    procs = sorted(psutil.process_iter(['pid','name','cpu_percent']), key=lambda p: p.info['cpu_percent'], reverse=True)
    for p in procs[:20]:
        f.write(f"PID {p.info['pid']} | {p.info['name']} | CPU {p.info['cpu_percent']}%\n")
    f.write("\n")

    f.write("[CONEXOES DE REDE ATIVAS]\n")
    for c in psutil.net_connections(kind="inet"):
        if c.raddr:
            f.write(f"{c.laddr.ip}:{c.laddr.port} -> {c.raddr.ip}:{c.raddr.port} | PID {c.pid}\n")
    f.write("\n")

    if os.name == "nt":
        f.write("[WINDOWS DEFENDER - STATUS]\n")
        f.write(run("powershell Get-MpComputerStatus") + "\n")

        f.write("[AMEACAS DETECTADAS]\n")
        f.write(run("powershell Get-MpThreat") + "\n")

        f.write("[PROGRAMAS DE INICIALIZACAO]\n")
        f.write(run("wmic startup get Caption,Command") + "\n")
    else:
        f.write("[SERVICOS ATIVOS]\n")
        f.write(run("systemctl list-units --type=service --state=running") + "\n")

        f.write("[ARQUIVOS SUID/SGID]\n")
        f.write(run("find / -xdev \\( -perm -4000 -o -perm -2000 \\) -type f 2>/dev/null") + "\n")

    f.write("============================================\n")
    f.write("FIM DO RELATORIO\n")
    f.write("============================================\n")

print("Verificacao concluida.")
print(f"Relatorio gerado em: {REPORT}")

#REQUISITOS: pip install psutil