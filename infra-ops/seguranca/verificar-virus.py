"""Checagem básica de segurança: processos, conexões e, por SO, Defender ou serviços.

Requisito: pip install psutil
"""

import platform
import subprocess
import time
from datetime import datetime
from pathlib import Path

import psutil

RELATORIO = Path("relatorio-seguranca.txt")

COMANDOS_WINDOWS = {
    "Status do Windows Defender": ["powershell", "-NoProfile", "Get-MpComputerStatus | Format-List"],
    "Ameaças detectadas": ["powershell", "-NoProfile", "Get-MpThreat | Format-List"],
    "Programas de inicialização": [
        "powershell",
        "-NoProfile",
        "Get-CimInstance Win32_StartupCommand | Format-Table Name,Command,Location -AutoSize -Wrap",
    ],
}

COMANDOS_LINUX = {
    "Serviços em execução": ["systemctl", "list-units", "--type=service", "--state=running"],
    "Arquivos SUID/SGID": ["find", "/", "-xdev", "(", "-perm", "-4000", "-o", "-perm", "-2000", ")", "-type", "f"],
}


def executar(comando):
    """Roda o comando e devolve a saída, ou o motivo da falha."""
    try:
        resultado = subprocess.run(comando, capture_output=True, text=True, errors="replace")
    except FileNotFoundError:
        return f"(comando '{comando[0]}' não encontrado)\n"
    return resultado.stdout + resultado.stderr


def processos_por_cpu(limite=20):
    """Lista os processos que mais usam CPU. O primeiro cpu_percent é sempre 0, então mede duas vezes."""
    processos = list(psutil.process_iter(["pid", "name"]))
    for p in processos:
        try:
            p.cpu_percent(None)
        except psutil.Error:
            pass
    time.sleep(1)

    uso = []
    for p in processos:
        try:
            if p.pid != 0:  # "System Idle Process" soma o CPU ocioso
                uso.append((p.cpu_percent(None), p.pid, p.info["name"]))
        except psutil.Error:
            pass

    uso.sort(reverse=True)
    return "".join(f"PID {pid:>6} | {nome} | CPU {cpu}%\n" for cpu, pid, nome in uso[:limite])


def conexoes_ativas():
    linhas = []
    try:
        conexoes = psutil.net_connections(kind="inet")
    except psutil.AccessDenied:
        return "(sem permissão, rode como administrador/root)\n"

    for c in conexoes:
        if c.raddr:
            linhas.append(f"{c.laddr.ip}:{c.laddr.port} -> {c.raddr.ip}:{c.raddr.port} | PID {c.pid}\n")
    return "".join(linhas)


def main():
    comandos = COMANDOS_WINDOWS if platform.system() == "Windows" else COMANDOS_LINUX

    secoes = {
        "Sistema": platform.platform() + "\n",
        "Processos (top CPU)": processos_por_cpu(),
        "Conexões de rede ativas": conexoes_ativas(),
    }
    for titulo, comando in comandos.items():
        print(f"[+] {titulo}")
        secoes[titulo] = executar(comando)

    with RELATORIO.open("w", encoding="utf-8") as f:
        f.write(f"Verificação básica de segurança\nData: {datetime.now():%d/%m/%Y %H:%M:%S}\n")
        for titulo, conteudo in secoes.items():
            f.write(f"\n--- {titulo} ---\n{conteudo}")

    print(f"\nRelatório gerado em: {RELATORIO.resolve()}")


if __name__ == "__main__":
    main()
