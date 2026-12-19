-- Modelo dimensional (esquema estrela) dos voos domésticos de 2025
-- Fato: fato_voo (um registro por voo)
-- Dimensões: dim_companhia, dim_aeroporto, dim_data

DROP TABLE IF EXISTS fato_voo;
DROP TABLE IF EXISTS dim_companhia;
DROP TABLE IF EXISTS dim_aeroporto;
DROP TABLE IF EXISTS dim_data;

CREATE TABLE dim_companhia (
    cia_icao    CHAR(3)      PRIMARY KEY,
    cia_nome    VARCHAR(150) NOT NULL
);

CREATE TABLE dim_aeroporto (
    aeroporto_icao  CHAR(4)      PRIMARY KEY,
    aeroporto_nome  VARCHAR(200) NOT NULL,
    cidade          VARCHAR(100),
    uf              CHAR(2)
);

CREATE TABLE dim_data (
    data            DATE        PRIMARY KEY,
    ano             SMALLINT    NOT NULL,
    mes             SMALLINT    NOT NULL,
    nome_mes        VARCHAR(10) NOT NULL,
    dia             SMALLINT    NOT NULL,
    dia_semana      SMALLINT    NOT NULL,  -- 0 = segunda ... 6 = domingo
    nome_dia_semana VARCHAR(10) NOT NULL,
    fim_de_semana   BOOLEAN     NOT NULL
);

CREATE TABLE fato_voo (
    voo_id              SERIAL      PRIMARY KEY,
    data                DATE        NOT NULL REFERENCES dim_data (data),
    cia_icao            CHAR(3)     NOT NULL REFERENCES dim_companhia (cia_icao),
    origem_icao         CHAR(4)     NOT NULL REFERENCES dim_aeroporto (aeroporto_icao),
    destino_icao        CHAR(4)     NOT NULL REFERENCES dim_aeroporto (aeroporto_icao),
    numero_voo          VARCHAR(10) NOT NULL,
    modelo_aeronave     VARCHAR(10),
    assentos            SMALLINT,
    partida_prevista    TIMESTAMP,
    partida_real        TIMESTAMP,
    chegada_prevista    TIMESTAMP,
    chegada_real        TIMESTAMP,
    cancelado           BOOLEAN     NOT NULL,
    atraso_partida_min  INTEGER,
    atraso_chegada_min  INTEGER
);

-- Índices nas colunas mais usadas em filtros e JOINs
CREATE INDEX idx_fato_data    ON fato_voo (data);
CREATE INDEX idx_fato_cia     ON fato_voo (cia_icao);
CREATE INDEX idx_fato_origem  ON fato_voo (origem_icao);
CREATE INDEX idx_fato_destino ON fato_voo (destino_icao);
