"""Baixa imagens, scripts e CSS referenciados por uma página.

Uso: python baixar-assets.py https://exemplo.com [pasta_de_saida]
Requisito: pip install requests beautifulsoup4
"""

import sys
from pathlib import Path
from urllib.parse import urljoin, urlparse

import requests
from bs4 import BeautifulSoup

# Tag HTML -> atributo que guarda a URL do recurso
ATRIBUTO_POR_TAG = {"img": "src", "script": "src", "link": "href"}
TIMEOUT = 15


def caminho_local(url, pasta):
    """Espelha host/caminho da URL dentro da pasta de saída."""
    partes = urlparse(url)
    caminho = partes.path
    if not caminho or caminho.endswith("/"):
        caminho += "index"
    return pasta / partes.netloc / caminho.lstrip("/")


def baixar(url, pasta):
    destino = caminho_local(url, pasta)
    if destino.exists():
        return

    resposta = requests.get(url, timeout=TIMEOUT)
    resposta.raise_for_status()

    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_bytes(resposta.content)
    print(f"ok    {url}")


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)

    pagina = sys.argv[1]
    pasta = Path(sys.argv[2] if len(sys.argv) > 2 else "site_assets")

    html = requests.get(pagina, timeout=TIMEOUT)
    html.raise_for_status()
    soup = BeautifulSoup(html.text, "html.parser")

    for tag in soup.find_all(list(ATRIBUTO_POR_TAG)):
        valor = tag.get(ATRIBUTO_POR_TAG[tag.name])
        if not valor:
            continue

        url = urljoin(pagina, valor)
        if urlparse(url).scheme not in ("http", "https"):
            continue

        try:
            baixar(url, pasta)
        except requests.RequestException as erro:
            print(f"falha {url} ({erro})")


if __name__ == "__main__":
    main()
