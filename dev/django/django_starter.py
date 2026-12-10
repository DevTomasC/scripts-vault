"""Cria um projeto Django com virtualenv, app "core", .gitignore e banco MySQL opcional.

Uso: python django_starter.py [--base-path PASTA]
Funciona em Windows, Linux e macOS. Requer Python 3 com o módulo venv.
"""

import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

PASTA_PADRAO = Path.home() / "Documents" / "projects" / "python_projects"
NOME_VALIDO = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")

GITIGNORE = """\
.venv/
venv/
env/
__pycache__/
*.pyc
*.log
db.sqlite3
db.sqlite3-journal
.env
.env.*
!.env.example
media/
staticfiles/
.vscode/
.idea/
.DS_Store
Thumbs.db
.pytest_cache/
.mypy_cache/
.ruff_cache/
htmlcov/
.coverage
dist/
build/
*.egg-info/
"""


def erro(mensagem):
    sys.exit(f"ERRO: {mensagem}")


def etapa(texto):
    print(f"> {texto}")


def confirmar(pergunta):
    return input(f"{pergunta} [s/n] ").strip().lower() in ("s", "sim", "y", "yes")


def executar(comando, pasta):
    try:
        subprocess.run(comando, cwd=pasta, check=True)
    except FileNotFoundError:
        erro(f"programa não encontrado: {comando[0]}")
    except subprocess.CalledProcessError:
        erro(f"o comando falhou: {' '.join(map(str, comando))}")


def caminho_python_do_venv(venv):
    pasta = "Scripts" if sys.platform == "win32" else "bin"
    return venv / pasta / ("python.exe" if sys.platform == "win32" else "python")


def criar_banco_mysql(nome):
    if not NOME_VALIDO.match(nome):
        erro(f"nome inválido para banco MySQL: {nome} (sem espaço, hífen ou caractere especial).")

    sql = f"CREATE DATABASE IF NOT EXISTS {nome} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
    executar(["mysql", "-u", "root", "-p", "-e", sql], pasta=None)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--base-path", type=Path, default=PASTA_PADRAO, help="pasta onde o projeto será criado")
    args = parser.parse_args()

    nome_pasta = input("Nome da pasta do projeto: ").strip()
    nome_django = input("Nome do projeto Django (ex.: config, backend_core): ").strip()

    if not nome_pasta:
        erro("o nome da pasta está vazio.")
    if not NOME_VALIDO.match(nome_django):
        erro("nome do projeto Django inválido (use letras, números e _).")

    projeto = args.base_path / nome_pasta
    if projeto.exists():
        erro(f"a pasta já existe: {projeto}")

    etapa(f"Criando {projeto}")
    projeto.mkdir(parents=True)

    etapa("Criando virtualenv")
    executar([sys.executable, "-m", "venv", ".venv"], projeto)
    python = caminho_python_do_venv(projeto / ".venv")

    etapa("Instalando dependências")
    executar([python, "-m", "pip", "install", "--upgrade", "pip"], projeto)
    executar([python, "-m", "pip", "install", "django", "mysqlclient"], projeto)
    congelado = subprocess.run([python, "-m", "pip", "freeze"], cwd=projeto, capture_output=True, text=True, check=True)
    (projeto / "requirements.txt").write_text(congelado.stdout, encoding="utf-8")

    etapa("Criando projeto e app core")
    executar([python, "-m", "django", "startproject", nome_django, "."], projeto)
    executar([python, "manage.py", "startapp", "core"], projeto)

    (projeto / ".gitignore").write_text(GITIGNORE, encoding="utf-8")

    if confirmar("Criar banco MySQL com o nome da pasta?"):
        criar_banco_mysql(nome_pasta)

    ativar = r".venv\Scripts\activate" if sys.platform == "win32" else "source .venv/bin/activate"
    print(f"\nProjeto criado em {projeto}\nPara rodar:")
    print(f'  cd "{projeto}"\n  {ativar}\n  python manage.py runserver')

    if shutil.which("code") and confirmar("Abrir no VS Code?"):
        subprocess.run(["code", str(projeto)], shell=sys.platform == "win32")


if __name__ == "__main__":
    main()
