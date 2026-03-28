/*
================================================================================
  PROYECTO : An�lisis de Viviendas en Nashville
  FASE     : 3 � An�lisis Geogr�fico y Comparativa por Ciudades
  OBJETIVO : Comparar el comportamiento del mercado entre ciudades,
             identificar zonas premium, en crecimiento y rezagadas.
================================================================================
*/


-- ============================================================================
-- 3.1  RESUMEN GENERAL POR CIUDAD
-- Ranking completo: volumen, precio promedio, mediana y rango.
-- ============================================================================
SELECT
    ISNULL(Propiedad_Ciudad, 'Sin ciudad')              AS Ciudad,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 1)                       AS Pct_del_Mercado,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    ROUND(MIN(Precio_Venta), 0)                         AS Precio_Min,
    ROUND(MAX(Precio_Venta), 0)                         AS Precio_Max,
    ROUND(MAX(Precio_Venta) - MIN(Precio_Venta), 0)     AS Amplitud_Precios,
    -- Ranking por precio promedio (1 = m�s caro)
    RANK() OVER (ORDER BY AVG(Precio_Venta) DESC)       AS Ranking_Precio
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
  AND Propiedad_Ciudad IS NOT NULL
GROUP BY Propiedad_Ciudad
ORDER BY Total_Ventas DESC;


-- ============================================================================
-- 3.2  PRECIO DE CADA CIUDAD VS PROMEDIO GENERAL DEL MERCADO
-- Muestra qu� ciudades est�n por encima o por debajo del mercado.
-- Una diferencia positiva indica zona premium.
-- ============================================================================
WITH PromedioGeneral AS (
    SELECT ROUND(AVG(Precio_Venta), 0) AS Promedio_Mercado
    FROM vw_NashvilleHousing_Clean
    WHERE Precio_Categoria = 'Normal'
),
ResumenCiudad AS (
    SELECT
        ISNULL(Propiedad_Ciudad, 'Sin ciudad')          AS Ciudad,
        COUNT(*)                                        AS Total_Ventas,
        ROUND(AVG(Precio_Venta), 0)                     AS Precio_Promedio_Ciudad
    FROM vw_NashvilleHousing_Clean
    WHERE Precio_Categoria = 'Normal'
      AND Propiedad_Ciudad IS NOT NULL
    GROUP BY Propiedad_Ciudad
)
SELECT
    r.Ciudad,
    r.Total_Ventas,
    r.Precio_Promedio_Ciudad,
    g.Promedio_Mercado,
    r.Precio_Promedio_Ciudad - g.Promedio_Mercado       AS Diferencia_Abs,
    ROUND((r.Precio_Promedio_Ciudad - g.Promedio_Mercado)
        * 100.0 / g.Promedio_Mercado, 1)                AS Diferencia_Pct,
    CASE
        WHEN r.Precio_Promedio_Ciudad > g.Promedio_Mercado * 1.10 THEN 'Premium (+10%)'
        WHEN r.Precio_Promedio_Ciudad > g.Promedio_Mercado        THEN 'Sobre el mercado'
        WHEN r.Precio_Promedio_Ciudad > g.Promedio_Mercado * 0.90 THEN 'En la media'
        ELSE                                                           'Bajo el mercado'
    END                                                 AS Clasificacion
FROM ResumenCiudad r
CROSS JOIN PromedioGeneral g
ORDER BY r.Precio_Promedio_Ciudad DESC;


-- ============================================================================
-- 3.3  CRECIMIENTO DE PRECIO POR CIUDAD ENTRE 2013 Y 2016
-- Compara el precio promedio del primer y �ltimo a�o para cada ciudad.
-- Identifica qu� mercados se revalorizaron m�s.
-- ============================================================================
WITH PrecioAnual AS (
    SELECT
        ISNULL(Propiedad_Ciudad, 'Sin ciudad')          AS Ciudad,
        Anio_Venta,
        ROUND(AVG(Precio_Venta), 0)                     AS Precio_Promedio,
        COUNT(*)                                        AS Total_Ventas
    FROM vw_NashvilleHousing_Clean
    WHERE Precio_Categoria = 'Normal'
      AND Propiedad_Ciudad IS NOT NULL
    GROUP BY Propiedad_Ciudad, Anio_Venta
),
Primero AS (SELECT Ciudad, Precio_Promedio AS Precio_2013 FROM PrecioAnual WHERE Anio_Venta = 2013),
Ultimo  AS (SELECT Ciudad, Precio_Promedio AS Precio_2016 FROM PrecioAnual WHERE Anio_Venta = 2016)
SELECT
    p.Ciudad,
    p.Precio_2013,
    u.Precio_2016,
    u.Precio_2016 - p.Precio_2013                      AS Variacion_Absoluta,
    ROUND((u.Precio_2016 - p.Precio_2013) * 100.0
        / NULLIF(p.Precio_2013, 0), 1)                  AS Variacion_Pct,
    CASE
        WHEN (u.Precio_2016 - p.Precio_2013) * 100.0
            / NULLIF(p.Precio_2013, 0) > 20  THEN 'Alto crecimiento'
        WHEN (u.Precio_2016 - p.Precio_2013) * 100.0
            / NULLIF(p.Precio_2013, 0) > 0   THEN 'Crecimiento moderado'
        WHEN (u.Precio_2016 - p.Precio_2013) * 100.0
            / NULLIF(p.Precio_2013, 0) = 0   THEN 'Estable'
        ELSE                                            'Ca�da'
    END                                                 AS Dinamica_Mercado
FROM Primero p
JOIN Ultimo u ON p.Ciudad = u.Ciudad
ORDER BY Variacion_Pct DESC;


-- ============================================================================
-- 3.4  CONCENTRACI�N DE MERCADO
-- �Cu�nto del volumen de ventas est� en las top 3 ciudades?
-- Mide si el mercado es centralizado o distribuido.
-- ============================================================================
WITH RankingCiudad AS (
    SELECT
        ISNULL(Propiedad_Ciudad, 'Sin ciudad')          AS Ciudad,
        COUNT(*)                                        AS Total_Ventas,
        SUM(Precio_Venta)                               AS Volumen_Dinero,
        RANK() OVER (ORDER BY COUNT(*) DESC)            AS Ranking
    FROM vw_NashvilleHousing_Clean
    WHERE Precio_Categoria = 'Normal'
      AND Propiedad_Ciudad IS NOT NULL
    GROUP BY Propiedad_Ciudad
)
SELECT
    Ciudad,
    Ranking,
    Total_Ventas,
    ROUND(Total_Ventas * 100.0 /
        SUM(Total_Ventas) OVER (), 1)                   AS Pct_Ventas,
    ROUND(SUM(Total_Ventas) OVER
        (ORDER BY Ranking ROWS UNBOUNDED PRECEDING)
        * 100.0 / SUM(Total_Ventas) OVER (), 1)         AS Pct_Acumulado,
    ROUND(Volumen_Dinero / 1000000.0, 1)                AS Volumen_Millones_USD
FROM RankingCiudad
ORDER BY Ranking;


-- ============================================================================
-- 3.5  COMPARATIVA DE PRECIO SEG�N ES_VACANTE POR CIUDAD
-- �Las propiedades vacantes se venden m�s baratas en todas las ciudades?
-- ============================================================================
SELECT
    ISNULL(Propiedad_Ciudad, 'Sin ciudad')              AS Ciudad,
    Es_Vacante,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    -- Diferencia de precio entre vacante y no-vacante dentro de la misma ciudad
    ROUND(AVG(Precio_Venta) -
        AVG(AVG(Precio_Venta)) OVER (PARTITION BY Propiedad_Ciudad)
    , 0)                                                AS Dif_vs_Prom_Ciudad
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
  AND Propiedad_Ciudad IS NOT NULL
  AND Es_Vacante IN ('S�', 'No')
GROUP BY Propiedad_Ciudad, Es_Vacante
ORDER BY Ciudad, Es_Vacante;