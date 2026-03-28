/*
================================================================================
  PROYECTO : An�lisis de Viviendas en Nashville
  FASE     : 4 � Segmentaci�n de Propietarios y Perfiles
  OBJETIVO : Analizar el comportamiento del mercado seg�n el tipo de
             propietario (ocupa vs inversor), vacante y actividad repetida.
================================================================================
*/


-- ============================================================================
-- 4.1  DISTRIBUCI�N GENERAL DE TIPOS DE PROPIETARIO
-- �Cu�nto del mercado es residencial vs inversi�n?
-- ============================================================================
SELECT
    Tipo_Propietario,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 1)                       AS Pct_del_Total,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    ROUND(MIN(Precio_Venta), 0)                         AS Precio_Min,
    ROUND(MAX(Precio_Venta), 0)                         AS Precio_Max
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Tipo_Propietario
ORDER BY Total_Ventas DESC;


-- ============================================================================
-- 4.2  TIPO DE PROPIETARIO POR CIUDAD
-- �Hay ciudades m�s orientadas a inversi�n que otras?
-- ============================================================================
SELECT
    ISNULL(Propiedad_Ciudad, 'Sin ciudad')              AS Ciudad,
    Tipo_Propietario,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (PARTITION BY Propiedad_Ciudad), 1)
                                                        AS Pct_Dentro_Ciudad,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
  AND Propiedad_Ciudad IS NOT NULL
  AND Tipo_Propietario IN ('Propietario-ocupa', 'Inversionista / Arrendador')
GROUP BY Propiedad_Ciudad, Tipo_Propietario
ORDER BY Ciudad, Tipo_Propietario;


-- ============================================================================
-- 4.3  AN�LISIS DE PROPIEDADES VENDIDAS COMO VACANTE
-- �En qu� ciudades se concentran las ventas de propiedades vacantes?
-- �Qu� precio promedio tienen vs las no-vacantes?
-- ============================================================================
SELECT
    Es_Vacante,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 1)                       AS Pct_del_Total,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    ROUND(AVG(Precio_Venta) -
        AVG(AVG(Precio_Venta)) OVER ()
    , 0)                                                AS Dif_vs_Promedio_General
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
  AND Es_Vacante IN ('S�', 'No')
GROUP BY Es_Vacante;


-- ============================================================================
-- 4.4  EVOLUCI�N DEL RATIO VACANTE POR A�O
-- �Creci� o baj� la proporci�n de propiedades vacantes con el tiempo?
-- ============================================================================
SELECT
    Anio_Venta,
    COUNT(*)                                            AS Total_Ventas,
    SUM(CASE WHEN Es_Vacante = 'S�' THEN 1 ELSE 0 END) AS Vendidas_Vacante,
    ROUND(SUM(CASE WHEN Es_Vacante = 'S�' THEN 1.0 ELSE 0 END)
        * 100.0 / COUNT(*), 1)                          AS Pct_Vacante,
    -- Cambio del ratio vs a�o anterior
    ROUND(
        SUM(CASE WHEN Es_Vacante = 'S�' THEN 1.0 ELSE 0 END) * 100.0 / COUNT(*) -
        LAG(SUM(CASE WHEN Es_Vacante = 'S�' THEN 1.0 ELSE 0 END) * 100.0 / COUNT(*))
            OVER (ORDER BY Anio_Venta)
    , 1)                                                AS Variacion_Pct_Vacante
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Anio_Venta
ORDER BY Anio_Venta;


-- ============================================================================
-- 4.5  PROPIETARIOS M�S ACTIVOS (INVERSORES REPETIDOS)
-- Due�os que aparecen en m�ltiples ventas: posibles grandes inversores.
-- Excluye "No registrado" ya que no representa un propietario real.
-- ============================================================================
SELECT TOP 20
    Nombre_Dueno,
    COUNT(*)                                            AS Total_Propiedades_Vendidas,
    ROUND(SUM(Precio_Venta), 0)                         AS Volumen_Total_USD,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    MIN(Fecha_Venta)                                    AS Primera_Venta,
    MAX(Fecha_Venta)                                    AS Ultima_Venta,
    COUNT(DISTINCT ISNULL(Propiedad_Ciudad, 'Sin ciudad'))
                                                        AS Ciudades_Distintas
FROM vw_NashvilleHousing_Clean
WHERE Tiene_Dueno = 1
  AND Precio_Categoria = 'Normal'
GROUP BY Nombre_Dueno
HAVING COUNT(*) > 5
ORDER BY Total_Propiedades_Vendidas DESC;


-- ============================================================================
-- 4.6  CRUCE: TIPO PROPIETARIO � VACANTE � RANGO DE PRECIO
-- Tabla de segmentaci�n completa para entender perfiles compuestos.
-- ============================================================================
SELECT
    Tipo_Propietario,
    Es_Vacante,
    Rango_Precio,
    COUNT(*)                                            AS Total_Ventas,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2)                       AS Pct_del_Total
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
  AND Es_Vacante IN ('S�', 'No')
  AND Tipo_Propietario IN ('Propietario-ocupa', 'Inversionista / Arrendador')
GROUP BY Tipo_Propietario, Es_Vacante, Rango_Precio
ORDER BY Tipo_Propietario, Es_Vacante, MIN(Precio_Venta);


-- ============================================================================
-- 4.7  PROPIETARIOS FUERA DE TENNESSEE (�inversi�n desde otros estados?)
-- Los due�os con Dueno_Estado <> 'TN' compraron desde fuera del estado.
-- ============================================================================
SELECT
    ISNULL(Dueno_Estado, 'Sin estado')                  AS Estado_Dueno,
    COUNT(*)                                            AS Total_Propiedades,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 1)                       AS Pct_del_Total,
    ROUND(AVG(Precio_Venta), 0)                         AS Precio_Promedio
FROM vw_NashvilleHousing_Clean
WHERE Precio_Categoria = 'Normal'
GROUP BY Dueno_Estado
ORDER BY Total_Propiedades DESC;