-- Consultas de negócio sobre a pontualidade dos voos domésticos em 2025
-- Critério de atraso: partida 30 minutos ou mais após o previsto (critério da ANAC)


-- 1. Visão geral do ano
SELECT
    COUNT(*)                                                         AS total_voos,
    ROUND(100.0 * AVG(cancelado::INT), 2)                            AS pct_cancelados,
    ROUND(100.0 * AVG((atraso_partida_min >= 30)::INT)
          FILTER (WHERE NOT cancelado), 2)                           AS pct_atrasados,
    ROUND(AVG(atraso_partida_min) FILTER (WHERE atraso_partida_min >= 30), 1)
                                                                     AS atraso_medio_quando_atrasa_min
FROM fato_voo;


-- 2. Pontualidade por companhia (mínimo de 1.000 voos)
SELECT
    c.cia_nome,
    COUNT(*)                                                         AS voos,
    ROUND(100.0 * AVG(f.cancelado::INT), 2)                          AS pct_cancelados,
    ROUND(100.0 * AVG((f.atraso_partida_min >= 30)::INT)
          FILTER (WHERE NOT f.cancelado), 2)                         AS pct_atrasados
FROM fato_voo f
JOIN dim_companhia c ON c.cia_icao = f.cia_icao
GROUP BY c.cia_nome
HAVING COUNT(*) >= 1000
ORDER BY pct_atrasados DESC;


-- 3. Participação de mercado por companhia (window function sem PARTITION)
SELECT
    c.cia_nome,
    COUNT(*)                                                         AS voos,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)               AS pct_dos_voos
FROM fato_voo f
JOIN dim_companhia c ON c.cia_icao = f.cia_icao
GROUP BY c.cia_nome
ORDER BY voos DESC;


-- 4. Ranking mensal: qual companhia foi a mais pontual em cada mês? (RANK + PARTITION BY)
WITH atraso_mensal AS (
    SELECT
        d.mes,
        d.nome_mes,
        f.cia_icao,
        ROUND(100.0 * AVG((f.atraso_partida_min >= 30)::INT), 2)     AS pct_atrasados
    FROM fato_voo f
    JOIN dim_data d ON d.data = f.data
    WHERE NOT f.cancelado
      AND f.cia_icao IN ('AZU', 'GLO', 'TAM')   -- as três maiores
    GROUP BY d.mes, d.nome_mes, f.cia_icao
)
SELECT
    mes,
    nome_mes,
    cia_icao,
    pct_atrasados,
    RANK() OVER (PARTITION BY mes ORDER BY pct_atrasados) AS posicao
FROM atraso_mensal
ORDER BY mes, posicao;


-- 5. Variação do atraso mês a mês (LAG)
WITH mensal AS (
    SELECT
        d.mes,
        d.nome_mes,
        ROUND(100.0 * AVG((f.atraso_partida_min >= 30)::INT), 2)     AS pct_atrasados
    FROM fato_voo f
    JOIN dim_data d ON d.data = f.data
    WHERE NOT f.cancelado
    GROUP BY d.mes, d.nome_mes
)
SELECT
    mes,
    nome_mes,
    pct_atrasados,
    LAG(pct_atrasados) OVER (ORDER BY mes)                           AS mes_anterior,
    pct_atrasados - LAG(pct_atrasados) OVER (ORDER BY mes)           AS variacao_pp
FROM mensal
ORDER BY mes;


-- 6. As 10 rotas com maior índice de atraso (mínimo de 1.000 voos)
SELECT
    o.cidade || ' (' || f.origem_icao || ')'                         AS origem,
    de.cidade || ' (' || f.destino_icao || ')'                       AS destino,
    COUNT(*)                                                         AS voos,
    ROUND(100.0 * AVG((f.atraso_partida_min >= 30)::INT), 2)         AS pct_atrasados
FROM fato_voo f
JOIN dim_aeroporto o  ON o.aeroporto_icao  = f.origem_icao
JOIN dim_aeroporto de ON de.aeroporto_icao = f.destino_icao
WHERE NOT f.cancelado
GROUP BY o.cidade, f.origem_icao, de.cidade, f.destino_icao
HAVING COUNT(*) >= 1000
ORDER BY pct_atrasados DESC
LIMIT 10;


-- 7. Atraso por dia da semana
SELECT
    d.dia_semana,
    d.nome_dia_semana,
    COUNT(*)                                                         AS voos,
    ROUND(100.0 * AVG((f.atraso_partida_min >= 30)::INT), 2)         AS pct_atrasados
FROM fato_voo f
JOIN dim_data d ON d.data = f.data
WHERE NOT f.cancelado
GROUP BY d.dia_semana, d.nome_dia_semana
ORDER BY d.dia_semana;


-- 8. Cancelamentos por estado de origem
SELECT
    a.uf,
    COUNT(*)                                                         AS voos,
    SUM(f.cancelado::INT)                                            AS cancelados,
    ROUND(100.0 * AVG(f.cancelado::INT), 2)                          AS pct_cancelados
FROM fato_voo f
JOIN dim_aeroporto a ON a.aeroporto_icao = f.origem_icao
GROUP BY a.uf
ORDER BY pct_cancelados DESC;


-- 9. Média móvel de 7 dias do % de atrasos (suaviza a variação diária)
WITH diario AS (
    SELECT
        data,
        100.0 * AVG((atraso_partida_min >= 30)::INT)                 AS pct_atrasados
    FROM fato_voo
    WHERE NOT cancelado
    GROUP BY data
)
SELECT
    data,
    ROUND(pct_atrasados, 2)                                          AS pct_atrasados_dia,
    ROUND(AVG(pct_atrasados) OVER (
        ORDER BY data ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2)  AS media_movel_7d
FROM diario
ORDER BY data;


-- 10. Os 10 piores dias do ano em atrasos
WITH diario AS (
    SELECT
        data,
        COUNT(*)                                                     AS voos,
        ROUND(100.0 * AVG((atraso_partida_min >= 30)::INT), 2)       AS pct_atrasados
    FROM fato_voo
    WHERE NOT cancelado
    GROUP BY data
)
SELECT
    d.data,
    d.nome_dia_semana,
    diario.voos,
    diario.pct_atrasados,
    DENSE_RANK() OVER (ORDER BY diario.pct_atrasados DESC)           AS posicao
FROM diario
JOIN dim_data d ON d.data = diario.data
ORDER BY posicao
LIMIT 10;
