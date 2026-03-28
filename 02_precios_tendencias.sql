/*
================================================================================
  PROYECTO : An�lisis de Viviendas en Nashville
  FASE     : 2 � An�lisis de Precios y Tendencias Temporales
  OBJETIVO : Entender c�mo evolucionaron los precios en el tiempo,
             detectar estacionalidad y calcular variaciones a�o a a�o.
================================================================================
*/


-- ============================================================================
-- 2.1  EVOLUCI�N ANUAL DE PRECIOS
-- Precio promedio, mediano y volumen por a�o.
-- Insight esperado: pico en 2015, correcci�n en 2016.
-- ============================================================================
SELECT
    Anio_Venta,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    ROUND(MIN(Precio_Venta), 0)                         AS Precio_Min,
    ROUND(MAX(Precio_Venta), 0)                         AS Precio_Max,
    -- Variaci�n del promedio respecto al a�o anterior
    ROUND(AVG(Precio_Venta) -
        LAG(AVG(Precio_Venta)) OVER (ORDER BY Anio_Venta)
    , 0)                                                AS Var_Abs_vs_Anio_Ant,
    ROUND(
        (AVG(Precio_Venta) - LAG(AVG(Precio_Venta)) OVER (ORDER BY Anio_Venta))
        * 100.0
        / NULLIF(LAG(AVG(Precio_Venta)) OVER (ORDER BY Anio_Venta), 0)
    , 1)                                                AS Var_Pct_vs_Anio_Ant
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'           -- excluir outliers para tendencia limpia
GROUP BY Anio_Venta
ORDER BY Anio_Venta;


-- ============================================================================
-- 2.2  EVOLUCI�N MENSUAL � SERIE DE TIEMPO COMPLETA
-- Permite detectar estacionalidad dentro de cada a�o.
-- (T�picamente los meses de primavera/verano tienen m�s actividad)
-- ============================================================================
SELECT
    Anio_Venta,
    Mes_Venta_Num,
    Mes_Venta_Nombre,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    -- Variaci�n respecto al mismo mes del a�o anterior
    ROUND(AVG(Precio_Venta) -
        LAG(AVG(Precio_Venta), 12) OVER (ORDER BY Anio_Venta, Mes_Venta_Num)
    , 0)                                                AS Var_Abs_Mismo_Mes_Ant,
    ROUND(
        (AVG(Precio_Venta) -
            LAG(AVG(Precio_Venta), 12) OVER (ORDER BY Anio_Venta, Mes_Venta_Num))
        * 100.0
        / NULLIF(LAG(AVG(Precio_Venta), 12)
            OVER (ORDER BY Anio_Venta, Mes_Venta_Num), 0)
    , 1)                                                AS Var_Pct_Mismo_Mes_Ant
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Anio_Venta, Mes_Venta_Num, Mes_Venta_Nombre
ORDER BY Anio_Venta, Mes_Venta_Num;


-- ============================================================================
-- 2.3  ESTACIONALIDAD � PRECIO PROMEDIO POR MES (TODOS LOS A�OS)
-- Agrupa todos los a�os para ver el patr�n estacional puro.
-- ============================================================================
SELECT
    Mes_Venta_Num,
    Mes_Venta_Nombre,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    -- Diferencia vs promedio global (para ver qu� meses est�n arriba o abajo)
    ROUND(AVG(Precio_Venta) - AVG(AVG(Precio_Venta)) OVER (), 0)
                                                        AS Desviacion_vs_Promedio_Global
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Mes_Venta_Num, Mes_Venta_Nombre
ORDER BY Mes_Venta_Num;


-- ============================================================================
-- 2.4  EVOLUCI�N POR TRIMESTRE
-- Vista m�s agregada que mensual, �til para reportes ejecutivos.
-- ============================================================================
SELECT
    Anio_Venta,
    Trimestre_Venta,
    CONCAT('Q', Trimestre_Venta, ' ', Anio_Venta)       AS Periodo,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    ROUND(SUM(Precio_Venta), 0)                         AS Volumen_Total_Vendido,
    ROUND(
        (AVG(Precio_Venta) -
            LAG(AVG(Precio_Venta), 4) OVER (ORDER BY Anio_Venta, Trimestre_Venta))
        * 100.0
        / NULLIF(LAG(AVG(Precio_Venta), 4)
            OVER (ORDER BY Anio_Venta, Trimestre_Venta), 0)
    , 1)                                                AS Var_Pct_Mismo_Q_Ant
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Anio_Venta, Trimestre_Venta
ORDER BY Anio_Venta, Trimestre_Venta;


-- ============================================================================
-- 2.5  PRECIO POR CIUDAD Y A�O � TABLA CRUZADA BASE
-- Permite ver qu� ciudades subieron m�s r�pido.
-- ============================================================================
SELECT
    ISNULL(Propiedad_Ciudad, 'Sin ciudad')              AS Ciudad,
    Anio_Venta,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    -- Variaci�n del precio de esa ciudad vs a�o anterior
    ROUND(
        AVG(Precio_Venta) -
        LAG(AVG(Precio_Venta)) OVER
            (PARTITION BY Propiedad_Ciudad ORDER BY Anio_Venta)
    , 0)                                                AS Var_Abs_Anio_Ant,
    ROUND(
        (AVG(Precio_Venta) -
            LAG(AVG(Precio_Venta)) OVER
                (PARTITION BY Propiedad_Ciudad ORDER BY Anio_Venta))
        * 100.0
        / NULLIF(LAG(AVG(Precio_Venta)) OVER
            (PARTITION BY Propiedad_Ciudad ORDER BY Anio_Venta), 0)
    , 1)                                                AS Var_Pct_Anio_Ant
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
  AND Propiedad_Ciudad IS NOT NULL
GROUP BY Propiedad_Ciudad, Anio_Venta
ORDER BY Propiedad_Ciudad, Anio_Venta;


-- ============================================================================
-- 2.6  TOP 5 MESES CON M�S VENTAS Y TOP 5 CON PRECIO M�S ALTO
-- ============================================================================
SELECT TOP 5
    CONCAT(Mes_Venta_Nombre, ' ', Anio_Venta)           AS Periodo,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Anio_Venta, Mes_Venta_Num, Mes_Venta_Nombre
ORDER BY Total_Ventas DESC;

SELECT TOP 5
    CONCAT(Mes_Venta_Nombre, ' ', Anio_Venta)           AS Periodo,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Anio_Venta, Mes_Venta_Num, Mes_Venta_Nombre
ORDER BY Precio_Promedio DESC;