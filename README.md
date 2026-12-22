# Pontualidade da aviação doméstica brasileira (2025)

Análise de **805 mil voos domésticos** operados no Brasil em 2025, com dados abertos da ANAC, para responder: **quais companhias, aeroportos, dias e horários concentram os atrasos e cancelamentos?**

Projeto de ponta a ponta: coleta com Python, limpeza e análise exploratória com Pandas, modelagem dimensional e consultas em PostgreSQL, e dashboard em Power BI.

![Visão geral do dashboard](powerbi/img/dashboard_visao_geral.png)

<details>
<summary>Mais telas (filtro da GOL e página de aeroportos e horários)</summary>

![Visão geral filtrada pela GOL](powerbi/img/dashboard_visao_geral_gol.png)

![Aeroportos e horários filtrado pela GOL](powerbi/img/dashboard_aeroportos_gol.png)

</details>

## Principais descobertas

| # | Descoberta |
|---|-----------|
| 1 | **1,7%** dos voos foram cancelados e **7,6%** das partidas atrasaram 30 minutos ou mais. |
| 2 | **Dezembro foi o pior mês**, com **15,8%** de partidas atrasadas, mais que o dobro da média do ano. |
| 3 | **O atraso cresce ao longo do dia**: cerca de 3% nas partidas das 5h às 6h contra cerca de 11% entre 17h e 22h (efeito cascata). |
| 4 | **Guarulhos tem o maior índice de atraso** entre os 10 aeroportos com mais voos: **11,3%**. |
| 5 | **Sexta-feira é o dia com mais atrasos**; sábado e domingo são os mais pontuais (cerca de 6%). |
| 6 | Entre as três maiores companhias, **a GOL foi a mais pontual** (6,1%, contra cerca de 8% de Azul e LATAM). |

> Critério de atraso: partida 30 minutos ou mais depois do horário previsto, o mesmo usado pela ANAC.

## Arquitetura

```
ANAC (CSV mensais) ──► Python (download) ──► Pandas (limpeza + EDA) ──► PostgreSQL (esquema estrela) ──► Power BI
```

## Modelo de dados (esquema estrela)

```
                 dim_data
                    │
dim_companhia ── fato_voo ── dim_aeroporto (origem / destino)
```

- **fato_voo**: um registro por voo, com horários previstos e reais, situação e atraso em minutos.
- **dim_companhia**: código ICAO e nome da companhia.
- **dim_aeroporto**: código ICAO, nome, cidade e UF.
- **dim_data**: calendário com mês, dia da semana e fim de semana.

## Tecnologias

- **Python** (Pandas, Matplotlib, Seaborn, SQLAlchemy)
- **PostgreSQL**: modelagem dimensional, JOINs, CTEs e window functions (`RANK`, `DENSE_RANK`, `LAG`, média móvel)
- **Power BI**: Power Query, relacionamentos, medidas DAX, tema personalizado e cartões em HTML/SVG gerados por DAX (visual HTML Content); salvo no formato de projeto `.pbip`, versionável no Git
- **Git e GitHub**

## Estrutura do repositório

```
├── data/                  # dados (não versionados; gerados pelos scripts)
├── notebooks/
│   └── 01_limpeza_eda.ipynb
├── powerbi/
│   ├── dashboard_pontualidade.pbip
│   ├── dashboard_pontualidade.Report/         # páginas e visuais (PBIR)
│   ├── dashboard_pontualidade.SemanticModel/  # modelo, relacionamentos e medidas (TMDL)
│   └── img/                                   # prints do dashboard
├── sql/
│   ├── 01_criar_tabelas.sql
│   └── 02_consultas_negocio.sql
├── src/
│   ├── baixar_dados.py
│   └── carregar_postgres.py
└── requirements.txt
```

## Como reproduzir

```bash
# 1. Ambiente
python -m venv .venv
source .venv/Scripts/activate        # Windows (Git Bash)
pip install -r requirements.txt

# 2. Dados
python src/baixar_dados.py

# 3. Limpeza e EDA
#    Rode notebooks/01_limpeza_eda.ipynb

# 4. Banco
#    Crie o banco "aviacao" no PostgreSQL e rode sql/01_criar_tabelas.sql
export PGPASSWORD='sua-senha'
python src/carregar_postgres.py

# 5. Consultas e dashboard
#    sql/02_consultas_negocio.sql e powerbi/dashboard_pontualidade.pbip
```

## Fonte dos dados

[ANAC - Voo Regular Ativo (VRA)](https://siros.anac.gov.br/siros/registros/diversos/vra/), dados abertos.

## Próximos passos

- Investigar a causa do pico de atrasos em dezembro.
- Analisar atrasos por rota (origem e destino).
- Automatizar a atualização mensal dos dados.

## Autor

**Vitor Barata**, estudante de Ciência de Dados na FIAP.
