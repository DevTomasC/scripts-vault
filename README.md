# scripts-vault

Biblioteca pessoal de automações, agrupada pelo **para que servem**. Duas regras:

- em `infra/<tópico>/`, os scripts Linux e multiplataforma ficam direto na pasta e os de Windows ficam isolados em `win/` (a mesma função existe nos dois sistemas);
- `dev/` não tem divisão por sistema (Python e JavaScript rodam em qualquer um).

```
scripts-vault/
├── infra/                  # máquinas, sistema operacional e rede
│   ├── diagnostico/        # coleta de informação (só lê, não altera nada)
│   ├── manutencao/         # limpeza, reparo e ajustes do sistema
│   ├── seguranca/          # antivírus e SentinelOne
│   ├── deploy/             # deploy e sincronização de repositórios
│   ├── docker/             # instalação do Docker
│   └── setup/              # máquina nova pronta
│       (Linux na raiz, Windows em win/)
└── dev/                    # automações de desenvolvimento
    ├── django/
    ├── fastapi/
    ├── seds/
    └── web_automation/
```

## infra

| Função | Linux (raiz do tópico) | `win/` |
|---|---|---|
| Varredura do sistema (SO, hardware, discos, drivers) | `diagnostico/varredura-automatica.sh` | `diagnostico/win/varredura-automatica.bat` |
| Teste de rede (interfaces, rotas, DNS, ping, portas) | `diagnostico/teste-rede.sh` | `diagnostico/win/teste-rede.bat` |
| Arquivos duplicados (SHA-256) | `manutencao/arquivos-duplicados.sh` | `manutencao/win/arquivos-duplicados.bat` |
| Reparo do sistema | `manutencao/reparo.sh` | `manutencao/win/reparo.bat` |
| Desativar serviços inúteis | `manutencao/desativar-servicos-inuteis.sh` | `manutencao/win/desativar-servicos-inuteis.bat` |
| Checagem de vírus e segurança | `seguranca/deteccao-virus.sh` | `seguranca/win/deteccao-virus.bat` |
| SentinelOne nesta máquina | `seguranca/configurar-sentinelone.sh` | `seguranca/win/configurar-sentinelone.ps1` |
| SentinelOne em várias VMs via SSH | `seguranca/install-sentinelone.sh` | `seguranca/win/install-sentinelone.ps1` |
| Docker nesta máquina | `docker/instalar-docker-ubuntu.sh` | `docker/win/instalar-docker-windows.ps1` |
| Docker em várias VMs via SSH | `docker/instalar-docker-ubuntu-remoto.sh` | `docker/win/instalar-docker-ubuntu-remoto.ps1` |
| Máquina nova pronta | `setup/setup-pos-instalacao-ubuntu.sh` | `setup/win/setup-pos-formatacao.{bat,ps1}` |
| Deploy com Docker Compose (git pull, rebuild, espera saudável, logs) | `deploy/deploy-compose.sh` | `deploy/win/deploy-compose.ps1` |
| Sincronizar repositórios git de várias máquinas via SSH (pede os IPs) | `deploy/sincronizar-repos.sh` | `deploy/win/sincronizar-repos.ps1` |

Multiplataforma: `seguranca/verificar-virus.py` (mesma checagem de segurança, com `psutil`).
Os scripts de relatório salvam `relatorio-*.txt` na pasta onde são executados.

## dev

| Script | O que faz |
|---|---|
| `django/django_starter.py` | Projeto Django com venv, app `core`, `.gitignore` e banco MySQL opcional |
| `fastapi/fast.py` | Estrutura de um projeto FastAPI em camadas, com venv e git |
| `seds/gesi.js` | CLI que cria um projeto a partir do template GESI: pergunta o repositório do template, banco, portas, realm Keycloak e domínio do cookie |
| `web_automation/baixar-assets.py` | Baixa imagens, scripts e CSS de uma página (`requests`, `beautifulsoup4`) |
| `web_automation/atualizacao-automatica.py` | Aperta F5 a cada 5 s; F8 liga/desliga (`keyboard`, `pyautogui`) |
| `web_automation/atualizacao-automatica.js` | Versão para colar no console do navegador; F8 liga/desliga |

## Como usar

```bash
./infra/diagnostico/teste-rede.sh
sudo ./infra/seguranca/deteccao-virus.sh
python dev/django/django_starter.py
```

```bat
:: Windows (os que pedem Administrador avisam)
infra\diagnostico\win\teste-rede.bat
```

## Convenções

- Nomes em português, `kebab-case`.
- Cada script é autocontido: os de relatório em shell trazem as próprias funções.
- `.bat` sem acentos (o cmd usa outra codificação); `.sh`, `.ps1` e `.py` em UTF-8.
- Fim de linha definido em `.gitattributes` (`.sh` em LF, `.bat` e `.ps1` em CRLF).
- Scripts que alteram o sistema pedem confirmação ou checam se estão como Administrador. Leia antes de rodar.

## Autor

Tomas Correa — [DevTomasC](https://github.com/DevTomasC)
