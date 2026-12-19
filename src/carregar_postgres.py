"""
Carrega a base limpa (data/processed) no PostgreSQL, no modelo estrela.

Antes de rodar:
1. Crie o banco "aviacao" no PostgreSQL.
2. Rode sql/01_criar_tabelas.sql nesse banco.
3. Defina a senha do PostgreSQL na variável de ambiente PGPASSWORD.

Uso (na raiz do projeto):
    python src/carregar_postgres.py
"""

import os
from pathlib import Path

import pandas as pd
from sqlalchemy import create_engine, text

RAIZ = Path(__file__).resolve().parent.parent
ARQUIVO = RAIZ / "data" / "processed" / "voos_domesticos_2025.csv"

USUARIO = os.getenv("PGUSER", "postgres")
SENHA = os.getenv("PGPASSWORD", "")
HOST = os.getenv("PGHOST", "localhost")
PORTA = os.getenv("PGPORT", "5432")
BANCO = os.getenv("PGDATABASE", "aviacao")

MESES = ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho",
         "agosto", "setembro", "outubro", "novembro", "dezembro"]
DIAS = ["segunda", "terça", "quarta", "quinta", "sexta", "sábado", "domingo"]


def ler_voos() -> pd.DataFrame:
    datas = ["partida_prevista", "partida_real", "chegada_prevista", "chegada_real"]
    df = pd.read_csv(ARQUIVO, dtype={"numero_voo": str, "codigo_di": str}, parse_dates=datas)
    # Data do voo: a partida prevista; se não houver (voo sem horário previsto), a real
    df["data"] = df["partida_prevista"].fillna(df["partida_real"]).dt.normalize()
    return df.dropna(subset=["data"])


def montar_dim_companhia(df: pd.DataFrame) -> pd.DataFrame:
    return df[["cia_icao", "cia_nome"]].drop_duplicates("cia_icao")


def montar_dim_aeroporto(df: pd.DataFrame) -> pd.DataFrame:
    origem = df[["origem_icao", "origem_nome"]].set_axis(["aeroporto_icao", "aeroporto_nome"], axis=1)
    destino = df[["destino_icao", "destino_nome"]].set_axis(["aeroporto_icao", "aeroporto_nome"], axis=1)
    dim = pd.concat([origem, destino]).drop_duplicates("aeroporto_icao")

    # A descrição segue o padrão "NOME - CIDADE - UF - BRASIL"
    partes = dim["aeroporto_nome"].str.rsplit(" - ", n=3, expand=True)
    dim["cidade"] = partes[1]
    dim["uf"] = partes[2].where(partes[2].str.len() == 2)
    return dim


def montar_dim_data(df: pd.DataFrame) -> pd.DataFrame:
    datas = pd.date_range(df["data"].min(), df["data"].max(), freq="D")
    return pd.DataFrame({
        "data": datas,
        "ano": datas.year,
        "mes": datas.month,
        "nome_mes": [MESES[m - 1] for m in datas.month],
        "dia": datas.day,
        "dia_semana": datas.dayofweek,
        "nome_dia_semana": [DIAS[d] for d in datas.dayofweek],
        "fim_de_semana": datas.dayofweek >= 5,
    })


def montar_fato(df: pd.DataFrame) -> pd.DataFrame:
    colunas = ["data", "cia_icao", "origem_icao", "destino_icao", "numero_voo",
               "modelo_aeronave", "assentos", "partida_prevista", "partida_real",
               "chegada_prevista", "chegada_real", "cancelado",
               "atraso_partida_min", "atraso_chegada_min"]
    fato = df[colunas].copy()
    for col in ["assentos", "atraso_partida_min", "atraso_chegada_min"]:
        fato[col] = fato[col].round().astype("Int64")  # Int64 aceita valores vazios
    return fato


def main() -> None:
    print("Lendo a base limpa...")
    df = ler_voos()

    tabelas = {
        "dim_companhia": montar_dim_companhia(df),
        "dim_aeroporto": montar_dim_aeroporto(df),
        "dim_data": montar_dim_data(df),
        "fato_voo": montar_fato(df),
    }

    engine = create_engine(f"postgresql+psycopg2://{USUARIO}:{SENHA}@{HOST}:{PORTA}/{BANCO}")

    with engine.begin() as conexao:
        # Limpa as tabelas antes de carregar, para poder rodar o script mais de uma vez
        conexao.execute(text("TRUNCATE fato_voo, dim_companhia, dim_aeroporto, dim_data RESTART IDENTITY"))
        # Dimensões primeiro, fato por último (a fato depende das dimensões)
        for nome, tabela in tabelas.items():
            print(f"Carregando {nome} ({len(tabela):,} linhas)...")
            tabela.to_sql(nome, conexao, if_exists="append", index=False, chunksize=10_000, method="multi")

    print("Carga concluída.")


if __name__ == "__main__":
    main()
