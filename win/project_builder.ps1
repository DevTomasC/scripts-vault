# criar_projeto_django.ps1
# Desenvolvido por Engenheiro de Software: Tomas Correa

Write-Host ""
Write-Host "Desenvolvido por Engenheiro de Software: Tomas Correa" -ForegroundColor Magenta
Start-Sleep -Seconds 3

$ErrorActionPreference = "Stop"

$basePath = "C:\Users\devtom\Documents\projects\python_projects"

function Exec-Step {
    param (
        [string]$Descricao,
        [string]$Comando,
        [scriptblock]$Acao
    )

    Write-Host ""

    Write-Host "> $Descricao.. " -ForegroundColor Cyan -NoNewline
    Write-Host "$Comando" -ForegroundColor Red

    Start-Sleep -Seconds 2

    & $Acao
}

$pastaProjeto = Read-Host "Nome da pasta do projeto"
$nomeDjango = Read-Host "Nome do projeto Django"

if ([string]::IsNullOrWhiteSpace($pastaProjeto)) {
    Write-Host "ERRO: nome da pasta vazio." -ForegroundColor Red
    exit 1
}

if ([string]::IsNullOrWhiteSpace($nomeDjango)) {
    Write-Host "ERRO: nome do projeto Django vazio." -ForegroundColor Red
    exit 1
}

if ($nomeDjango -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') {
    Write-Host "ERRO: nome do projeto Django inválido. Use algo como: config, sistema, backend_core" -ForegroundColor Red
    exit 1
}

$projectPath = Join-Path $basePath $pastaProjeto

if (Test-Path $projectPath) {
    Write-Host "ERRO: a pasta já existe: $projectPath" -ForegroundColor Red
    exit 1
}

Exec-Step "criando pasta do projeto" "mkdir `"$projectPath`"" {
    New-Item -ItemType Directory -Path $projectPath | Out-Null
}

Exec-Step "indo para a pasta do projeto" "cd `"$projectPath`"" {
    Set-Location $projectPath
}

Exec-Step "criando virtualenv python" "python -m venv .venv" {
    python -m venv .venv
}

Exec-Step "ativando ambiente virtual" ".\.venv\Scripts\Activate.ps1" {
    .\.venv\Scripts\Activate.ps1
}

Exec-Step "atualizando pip" "python -m pip install --upgrade pip" {
    python -m pip install --upgrade pip
}

Exec-Step "instalando django e mysqlclient" "pip install django mysqlclient" {
    python -m pip install django mysqlclient
}

Exec-Step "gerando requirements.txt" "pip freeze > requirements.txt" {
    python -m pip freeze | Out-File -FilePath "requirements.txt" -Encoding UTF8
}

Exec-Step "criando projeto django" "django-admin startproject $nomeDjango ." {
    django-admin startproject $nomeDjango .
}

Exec-Step "criando app core" "python manage.py startapp core" {
    python manage.py startapp core
}

$gitignoreContent = @'
.venv/
venv/
env/
__pycache__/
*.pyc
*.pyo
*.pyd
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
desktop.ini
.pytest_cache/
.mypy_cache/
.ruff_cache/
htmlcov/
.coverage
dist/
build/
*.egg-info/
'@

Exec-Step "criando arquivo gitignore" "New-Item .gitignore" {
    New-Item -ItemType File -Path ".gitignore" -Force | Out-Null
}

Exec-Step "gravando conteúdo no gitignore" "Set-Content .gitignore" {
    Set-Content -Path ".gitignore" -Value $gitignoreContent -Encoding UTF8
}

Exec-Step "abrindo gitignore no notepad" "notepad .gitignore" {
    Start-Process notepad ".gitignore"
}

Write-Host ""
$criarBanco = Read-Host "Criar banco MySQL com o mesmo nome da pasta do projeto? [s/n]"

if ($criarBanco -match '^(s|sim|y|yes)$') {

    $dbName = $pastaProjeto

    if ($dbName -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') {
        Write-Host "ERRO: nome inválido para banco MySQL: $dbName" -ForegroundColor Red
        Write-Host "Use nome sem espaço, sem hífen e sem caractere especial. Ex: projeto_cliente" -ForegroundColor Red
        exit 1
    }

    $sql = "CREATE DATABASE IF NOT EXISTS $dbName CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

    Exec-Step "criando banco mysql" $sql {
        mysql -u root -p -e $sql
    }
} else {
    Write-Host "Banco MySQL não criado." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Projeto criado com sucesso:" -ForegroundColor Green
Write-Host $projectPath

Write-Host ""
Write-Host "Para rodar:" -ForegroundColor Cyan
Write-Host "cd `"$projectPath`""
Write-Host ".\.venv\Scripts\Activate.ps1"
Write-Host "python manage.py runserver"

Write-Host ""
$abrirVSCode = Read-Host "Abrir VSCode? [s/n]"

if ($abrirVSCode -match '^(s|sim|y|yes)$') {
    Exec-Step "abrindo vscode no projeto" "code `"$projectPath`"" {
        code $projectPath
    }
} else {
    Write-Host "VSCode não aberto." -ForegroundColor Yellow
}
