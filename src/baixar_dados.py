"""
Baixa os arquivos mensais do VRA (Voo Regular Ativo) da ANAC.

Fonte: https://siros.anac.gov.br/siros/registros/diversos/vra/
Os arquivos são salvos em data/raw/ (pasta ignorada pelo Git).

Uso (na raiz do projeto):
    python src/baixar_dados.py            # baixa 2025
    python src/baixar_dados.py --ano 2024
"""

import argparse
from pathlib import Path

import requests

URL_BASE = "https://siros.anac.gov.br/siros/registros/diversos/vra/{ano}/VRA_{ano}_{mes:02d}.csv"
PASTA_RAW = Path(__file__).resolve().parent.parent / "data" / "raw"


def baixar_mes(ano: int, mes: int) -> None:
    destino = PASTA_RAW / f"VRA_{ano}_{mes:02d}.csv"

    # Se o arquivo já existe, não baixa de novo
    if destino.exists():
        print(f"[ok] {destino.name} já existe, pulando.")
        return

    url = URL_BASE.format(ano=ano, mes=mes)
    print(f"[baixando] {url}")

    # stream=True baixa em partes, sem carregar o arquivo inteiro na memória
    with requests.get(url, stream=True, timeout=120) as resposta:
        resposta.raise_for_status()  # gera erro se o download falhar
        with open(destino, "wb") as arquivo:
            for parte in resposta.iter_content(chunk_size=1024 * 1024):
                arquivo.write(parte)

    tamanho_mb = destino.stat().st_size / 1024 / 1024
    print(f"[ok] {destino.name} salvo ({tamanho_mb:.1f} MB)")


def main() -> None:
    parser = argparse.ArgumentParser(description="Baixa os dados VRA da ANAC.")
    parser.add_argument("--ano", type=int, default=2025, help="Ano a baixar (padrão: 2025)")
    args = parser.parse_args()

    PASTA_RAW.mkdir(parents=True, exist_ok=True)
    for mes in range(1, 13):
        baixar_mes(args.ano, mes)

    print("Download concluído.")


if __name__ == "__main__":
    main()
