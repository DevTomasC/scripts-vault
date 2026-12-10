#!/usr/bin/env python3
"""CRIA A ESTRUTURA DE UM PROJETO FASTAPI EM CAMADAS

USO:
    python script.py nome_do_seu_projeto

O QUE FAZ:
    - cria a pasta do projeto com a estrutura de pastas e arquivos
    - cria os __init__.py dos pacotes
    - cria o ambiente virtual em ./venv
    - inicializa um repositório git local
"""

import os
import shutil
import subprocess
import sys
from pathlib import Path

# Pacotes Python: recebem __init__.py
PACKAGES = [
    "app",
    "app/api",
    "app/api/v1",
    "app/api/v1/endpoints",
    "app/core",
    "app/models",
    "app/schemas",
    "app/services",
    "app/repositories",
    "app/db",
    "app/utils",
    "agents",
    "tests",
]

# Pastas sem código: recebem um .gitkeep para que o git rastreie a pasta vazia
FOLDERS = [
    "docs",
]

# Arquivos. {name} e {slug} são substituídos pelo nome do projeto.
FILES = {
    "app/main.py": """from fastapi import FastAPI

from app.api.router import api_router
from app.core.config import settings

app = FastAPI(title=settings.app_name)
app.include_router(api_router, prefix="/api")
""",
    "app/api/router.py": """from fastapi import APIRouter

from app.api.v1.endpoints import products, users

api_router = APIRouter()
api_router.include_router(users.router, prefix="/v1/users", tags=["users"])
api_router.include_router(products.router, prefix="/v1/products", tags=["products"])
""",
    "app/api/v1/endpoints/users.py": """from fastapi import APIRouter

router = APIRouter()


@router.get("/")
def list_users() -> list[dict]:
    return []
""",
    "app/api/v1/endpoints/products.py": """from fastapi import APIRouter

router = APIRouter()


@router.get("/")
def list_products() -> list[dict]:
    return []
""",
    "app/core/config.py": """from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "{name}"
    database_url: str = "sqlite:///./app.db"
    secret_key: str = "troque-me"

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")


settings = Settings()
""",
    "app/core/security.py": '"""TODO: autenticação e hash de senha."""\n',
    "app/models/user.py": '"""TODO: modelo User."""\n',
    "app/models/product.py": '"""TODO: modelo Product."""\n',
    "app/schemas/user.py": '"""TODO: schemas Pydantic de User."""\n',
    "app/schemas/product.py": '"""TODO: schemas Pydantic de Product."""\n',
    "app/services/user_service.py": '"""TODO: regras de negócio de User."""\n',
    "app/services/product_service.py": '"""TODO: regras de negócio de Product."""\n',
    "app/repositories/user_repository.py": '"""TODO: acesso a dados de User."""\n',
    "app/repositories/product_repository.py": '"""TODO: acesso a dados de Product."""\n',
    "app/db/session.py": """from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.core.config import settings

connect_args = {"check_same_thread": False} if settings.database_url.startswith("sqlite") else {}
engine = create_engine(settings.database_url, connect_args=connect_args)
SessionLocal = sessionmaker(bind=engine, autoflush=False)
""",
    "app/db/base.py": """from sqlalchemy.orm import DeclarativeBase


class Base(DeclarativeBase):
    pass
""",
    "app/utils/helpers.py": '"""TODO: funções auxiliares."""\n',
    "tests/test_users.py": """from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_list_users():
    response = client.get("/api/v1/users/")
    assert response.status_code == 200
""",
    "tests/test_products.py": """from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_list_products():
    response = client.get("/api/v1/products/")
    assert response.status_code == 200
""",
    ".env": """APP_NAME={name}
DATABASE_URL=sqlite:///./app.db
SECRET_KEY=troque-me
""",
    ".env.example": """APP_NAME={name}
DATABASE_URL=sqlite:///./app.db
SECRET_KEY=troque-por-uma-chave-segura
""",
    ".gitignore": """venv/
.env
__pycache__/
*.pyc
.pytest_cache/
*.db
.vscode/
.idea/
""",
    "pyproject.toml": """[project]
name = "{slug}"
version = "0.1.0"
requires-python = ">=3.11"
dependencies = [
    "fastapi",
    "uvicorn[standard]",
    "pydantic-settings",
    "sqlalchemy",
]

[project.optional-dependencies]
dev = ["pytest", "httpx"]

[tool.pytest.ini_options]
pythonpath = ["."]
testpaths = ["tests"]
""",
    "requirements.txt": """fastapi
uvicorn[standard]
pydantic-settings
sqlalchemy
pytest
httpx
""",
    "README.md": """# {name}

## Setup

```bash
python -m venv venv
# Windows: venv\\Scripts\\activate
# Linux/macOS: source venv/bin/activate
pip install -r requirements.txt
```

## Rodar

```bash
uvicorn app.main:app --reload
```

## Testes

```bash
pytest
```
""",
}


def write(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit("uso: python script.py nome_do_seu_projeto")

    name = sys.argv[1]
    slug = name.lower().replace(" ", "-")
    root = Path(name).resolve()

    if root.exists() and any(root.iterdir()):
        sys.exit(f"A pasta '{name}' já existe e não está vazia.")

    root.mkdir(parents=True, exist_ok=True)
    print(f"Criando projeto em {root}")

    for package in PACKAGES:
        write(root / package / "__init__.py", "")

    for folder in FOLDERS:
        write(root / folder / ".gitkeep", "")

    for relative_path, content in FILES.items():
        content = content.replace("{name}", name).replace("{slug}", slug)
        write(root / relative_path, content)

    print("Criando ambiente virtual em ./venv")
    subprocess.run([sys.executable, "-m", "venv", str(root / "venv")], check=True)

    if shutil.which("git"):
        print("Inicializando repo .git")
        subprocess.run(["git", "init"], cwd=root, check=True)
    else:
        print("git não instalado; pulando\n$ git init .")

    activate = (
        r"venv\Scripts\activate" if os.name == "nt" else "source venv/bin/activate"
    )

    print("\nProjeto criado com sucesso.")
    print(f"  cd {name}")
    print(f"  {activate}")
    print("  pip install -r requirements.txt")
    print("  uvicorn app.main:app --reload")


if __name__ == "__main__":
    main()
