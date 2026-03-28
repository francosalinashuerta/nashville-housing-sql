/*
================================================================================
  PROYECTO : An�lisis de Viviendas en Nashville
  FASE     : 5 � Resumen Ejecutivo y Vistas de Resultados Finales
  OBJETIVO : Consolidar los hallazgos clave en consultas �nicas que
             sirvan como entregable final del an�lisis.
================================================================================
*/


-- ============================================================================
-- 5.1  KPIs GENERALES DEL PROYECTO
-- Una sola consulta que resume todo el dataset.
-- ============================================================================
SELECT
    -- Volumen
    COUNT(*)                                            AS Total_Transacciones,
    COUNT(DISTINCT ID_Parcela)                          AS Parcelas_Unicas,
    COUNT(DISTINCT ISNULL(Propiedad_Ciudad, 'Sin ciudad'))
                                                        AS Ciudades_Cubiertas,

    -- Per�odo
    MIN(Fecha_Venta)                                    AS Inicio_Periodo,
    MAX(Fecha_Venta)                                    AS Fin_Periodo,

    -- Precios (excluyendo outliers IQR para m�tricas representativas)
    ROUND(AVG(CASE WHEN Precio_Categoria = 'Normal' THEN Precio_Venta END), 0)
                                                        AS Precio_Promedio,
    ROUND(MIN(CASE WHEN Precio_Categoria = 'Normal' THEN Precio_Venta END), 0)
                                                        AS Precio_Minimo,
    ROUND(MAX(CASE WHEN Precio_Categoria = 'Normal' THEN Precio_Venta END), 0)
                                                        AS Precio_Maximo,
    ROUND(SUM(CASE WHEN Precio_Categoria = 'Normal' THEN Precio_Venta END)
        / 1000000.0, 1)                                 AS Volumen_Total_Millones_USD,

    -- Calidad de datos
    ROUND(SUM(Tiene_Dueno) * 100.0 / COUNT(*), 1)       AS Pct_Con_Dueno_Registrado,
    ROUND(SUM(CASE WHEN Es_Vacante <> 'No especificado' THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*), 1)                          AS Pct_Vacante_Informado,

    -- Segmentaci�n
    ROUND(SUM(CASE WHEN Es_Vacante = 'S�' THEN 1.0 ELSE 0 END)
        * 100.0 / COUNT(*), 1)                          AS Pct_Vendido_Vacante,
    ROUND(SUM(CASE WHEN Tipo_Propietario = 'Propietario-ocupa' THEN 1.0 ELSE 0 END)
        * 100.0 / COUNT(*), 1)                          AS Pct_Propietario_Ocupa,

    -- Outliers
    SUM(CASE WHEN Precio_Venta > 620000 THEN 1 ELSE 0 END)
                                                        AS Outliers_IQR,
    SUM(CASE WHEN Precio_Venta > 5000000 THEN 1 ELSE 0 END)
                                                        AS Outliers_Extremos

FROM vw_NashvilleHousing_Clean;


-- ============================================================================
-- 5.2  VISTA RESUMEN: TABLA DE HALLAZGOS POR A�O
-- Combina volumen, precio, outliers y vacante en una sola tabla.
-- ============================================================================
SELECT
    Anio_Venta                                          AS A�o,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(CASE WHEN Precio_Categoria = 'Normal'
        THEN Precio_Venta END), 0)                      AS Precio_Promedio,
    ROUND(AVG(CASE WHEN Precio_Categoria = 'Normal'
        THEN Precio_Venta END)
        - LAG(ROUND(AVG(CASE WHEN Precio_Categoria = 'Normal'
            THEN Precio_Venta END), 0)) OVER (ORDER BY Anio_Venta)
    , 0)                                                AS Var_Precio_Abs,
    ROUND(
        (AVG(CASE WHEN Precio_Categoria = 'Normal' THEN Precio_Venta END) -
        LAG(AVG(CASE WHEN Precio_Categoria = 'Normal' THEN Precio_Venta END))
            OVER (ORDER BY Anio_Venta))
        * 100.0 /
        NULLIF(LAG(AVG(CASE WHEN Precio_Categoria = 'Normal' THEN Precio_Venta END))
            OVER (ORDER BY Anio_Venta), 0)
    , 1)                                                AS Var_Precio_Pct,
    ROUND(SUM(CASE WHEN Es_Vacante = 'S�' THEN 1.0 ELSE 0 END)
        * 100.0 / COUNT(*), 1)                          AS Pct_Vacante,
    SUM(CASE WHEN Precio_Venta > 620000 THEN 1 ELSE 0 END)
                                                        AS Outliers_IQR
FROM vw_NashvilleHousing_Clean
GROUP BY Anio_Venta
ORDER BY Anio_Venta;


-- ============================================================================
-- 5.3  RANKING FINAL DE CIUDADES � SCORECARD
-- Tabla comparativa de todas las ciudades con sus indicadores clave.
-- ============================================================================
SELECT
    ISNULL(Propiedad_Ciudad, 'Sin ciudad')              AS Ciudad,
    COUNT(*)                                            AS Total_Ventas,
    RANK() OVER (ORDER BY COUNT(*) DESC)                AS Ranking_Volumen,
    ROUND(AVG(CASE WHEN Precio_Categoria = 'Normal'
        THEN Precio_Venta END), 0)                      AS Precio_Promedio,
    RANK() OVER (ORDER BY AVG(CASE WHEN Precio_Categoria = 'Normal'
        THEN Precio_Venta END) DESC)                    AS Ranking_Precio,
    ROUND(SUM(CASE WHEN Es_Vacante = 'S�' THEN 1.0 ELSE 0 END)
        * 100.0 / COUNT(*), 1)                          AS Pct_Vacante,
    ROUND(SUM(CASE WHEN Tipo_Propietario = 'Propietario-ocupa'
        THEN 1.0 ELSE 0 END) * 100.0 / COUNT(*), 1)    AS Pct_Residencial,
    ROUND(SUM(CASE WHEN Precio_Venta > 620000 THEN 1.0 ELSE 0 END)
        * 100.0 / COUNT(*), 1)                          AS Pct_Outliers
FROM vw_NashvilleHousing_Clean
WHERE Propiedad_Ciudad IS NOT NULL
GROUP BY Propiedad_Ciudad
ORDER BY Ranking_Volumen;


-- ============================================================================
-- 5.4  INSIGHTS CLAVE � RESUMEN NARRATIVO EN SQL
-- Consultas puntuales que respaldan cada hallazgo del an�lisis.
-- ============================================================================

-- Hallazgo 1: �Cu�nto creci� el precio entre 2013 y 2015?
SELECT
    MAX(CASE WHEN Anio_Venta = 2013
        THEN ROUND(AVG(Precio_Venta), 0) END)           AS Precio_2013,
    MAX(CASE WHEN Anio_Venta = 2015
        THEN ROUND(AVG(Precio_Venta), 0) END)           AS Precio_2015,
    MAX(CASE WHEN Anio_Venta = 2015
        THEN ROUND(AVG(Precio_Venta), 0) END) -
    MAX(CASE WHEN Anio_Venta = 2013
        THEN ROUND(AVG(Precio_Venta), 0) END)           AS Variacion_Absoluta,
    ROUND(
        (MAX(CASE WHEN Anio_Venta = 2015 THEN AVG(Precio_Venta) END) -
         MAX(CASE WHEN Anio_Venta = 2013 THEN AVG(Precio_Venta) END))
        * 100.0 /
        NULLIF(MAX(CASE WHEN Anio_Venta = 2013 THEN AVG(Precio_Venta) END), 0)
    , 1)                                                AS Crecimiento_Pct_2013_2015
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Anio_Venta;

-- Hallazgo 2: Ciudad m�s cara vs m�s barata (con m�nimo 100 ventas)
SELECT TOP 1 WITH TIES
    ISNULL(Propiedad_Ciudad, 'Sin ciudad')              AS Ciudad,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    CASE WHEN RANK() OVER (ORDER BY AVG(Precio_Venta) DESC) = 1
         THEN 'M�s cara' ELSE 'M�s barata' END          AS Posicion
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
  AND Propiedad_Ciudad IS NOT NULL
GROUP BY Propiedad_Ciudad
HAVING COUNT(*) >= 100
ORDER BY AVG(Precio_Venta) DESC;

-- Hallazgo 3: �Qu� mes concentra m�s ventas hist�ricamente?
SELECT TOP 3
    Mes_Venta_Nombre,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Mes_Venta_Num, Mes_Venta_Nombre
ORDER BY Total_Ventas DESC;

-- Hallazgo 4: �Cu�nto m�s caro compra un inversionista vs un propietario-ocupa?
SELECT
    Tipo_Propietario,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    ROUND(AVG(Precio_Venta) - AVG(AVG(Precio_Venta)) OVER (), 0)
                                                        AS Diferencia_vs_Promedio
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
  AND Tipo_Propietario IN ('Propietario-ocupa', 'Inversionista / Arrendador')
GROUP BY Tipo_Propietario;