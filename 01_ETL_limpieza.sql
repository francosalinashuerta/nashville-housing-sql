/*
--------------------------------------------------------------------------------
PROYECTO: Limpieza de Datos de Viviendas en Nashville
HERRAMIENTA: SQL Server (T-SQL)
OBJETIVO: Estandarizar formatos, rellenar nulos y eliminar duplicados.
--------------------------------------------------------------------------------
*/


CREATE OR ALTER VIEW vw_NashvilleHousing_Clean AS
 
WITH AddressLookup AS (
    -- ─────────────────────────────────────────────────────────────────────────
    -- CTE 1: Imputación de PropertyAddress faltantes usando el mismo ParcelID.
    -- Usamos DISTINCT para evitar duplicar filas en el JOIN posterior.
    -- ─────────────────────────────────────────────────────────────────────────
    SELECT DISTINCT
        ParcelID,
        PropertyAddress
    FROM [NashvilleHousing].[dbo].[Nashville Housing]
    WHERE PropertyAddress IS NOT NULL
),
 
CleanBase AS (
    -- ─────────────────────────────────────────────────────────────────────────
    -- CTE 2: Unión principal + eliminación de duplicados + filtro de fechas.
    -- ROW_NUMBER sobre las 5 columnas que definen unicidad real de una venta.
    -- [CAMBIO] Se agrega filtro de años válidos (2013-2016).
    -- ─────────────────────────────────────────────────────────────────────────
    SELECT
        nh.UniqueID,
        nh.ParcelID,
        CONVERT(DATE, nh.SaleDate)                              AS Fecha_Venta,
        nh.SalePrice                                            AS Precio_Venta,
        nh.OwnerName                                            AS Nombre_Dueno,
        ISNULL(nh.PropertyAddress, al.PropertyAddress)          AS Direccion_Propiedad_Base,
        nh.OwnerAddress                                         AS Direccion_Dueno_Base,
        nh.SoldAsVacant                                         AS Vendido_Como_Vacante,
        nh.LegalReference                                       AS Referencia_Legal,
        ROW_NUMBER() OVER (
            PARTITION BY
                nh.ParcelID,
                nh.PropertyAddress,
                nh.SalePrice,
                nh.SaleDate,
                nh.LegalReference
            ORDER BY nh.UniqueID
        )                                                       AS row_num
    FROM [NashvilleHousing].[dbo].[Nashville Housing] nh
    LEFT JOIN AddressLookup al
        ON nh.ParcelID = al.ParcelID
    -- [CAMBIO] Excluir registros con año fuera del rango válido del dataset
    WHERE YEAR(CONVERT(DATE, nh.SaleDate)) BETWEEN 2013 AND 2016
)
 
-- ============================================================================
-- SELECCIÓN FINAL — Solo registros únicos (row_num = 1)
-- ============================================================================
SELECT
 
    -- ── IDENTIFICADORES ──────────────────────────────────────────────────────
    UniqueID                                                    AS ID_Unico,
    ParcelID                                                    AS ID_Parcela,
 
    -- ── FECHA Y TIEMPO ───────────────────────────────────────────────────────
    Fecha_Venta,
    -- [CAMBIO 2] Columnas de tiempo desagregadas para Power BI
    YEAR(Fecha_Venta)                                           AS Anio_Venta,
    MONTH(Fecha_Venta)                                          AS Mes_Venta_Num,
    -- [CAMBIO 8] Nombre de mes en español para ejes de gráficos
    DATENAME(MONTH, Fecha_Venta)                                AS Mes_Venta_Nombre,
    DATEPART(QUARTER, Fecha_Venta)                              AS Trimestre_Venta,
 
    -- ── PRECIO ───────────────────────────────────────────────────────────────
    Precio_Venta,
    -- [CAMBIO] Flag de outlier para filtrar en Power BI sin perder el dato
    CASE
        WHEN Precio_Venta > 5000000  THEN 'Outlier (> $5M)'
        WHEN Precio_Venta < 1000     THEN 'Sospechoso (< $1K)'
        ELSE                              'Normal'
    END                                                         AS Precio_Categoria,
    -- [CAMBIO] Segmentación por tramos de precio (útil en gráficos)
    CASE
        WHEN Precio_Venta <  100000                        THEN '< $100K'
        WHEN Precio_Venta >= 100000 AND Precio_Venta < 200000 THEN '$100K - $200K'
        WHEN Precio_Venta >= 200000 AND Precio_Venta < 350000 THEN '$200K - $350K'
        WHEN Precio_Venta >= 350000 AND Precio_Venta < 600000 THEN '$350K - $600K'
        WHEN Precio_Venta >= 600000 AND Precio_Venta < 1000000 THEN '$600K - $1M'
        ELSE                                                    '> $1M'
    END                                                         AS Rango_Precio,
 
    -- ── PROPIETARIO ──────────────────────────────────────────────────────────
    Nombre_Dueno,
    -- [CAMBIO] Flag binario: 1 = tiene dueño registrado, 0 = no registrado
    CASE WHEN Nombre_Dueno = 'No registrado' THEN 0 ELSE 1
    END                                                         AS Tiene_Dueno,
 
    -- ── DIRECCIÓN DE PROPIEDAD ───────────────────────────────────────────────
    -- La dirección ya viene en formato "Calle, Ciudad" (separada por coma)
    TRIM(ISNULL(
        PARSENAME(REPLACE(Direccion_Propiedad_Base, ',', '.'), 2),
        'Sin dirección'
    ))                                                          AS Propiedad_Calle,
    -- [CAMBIO 6] NULLIF convierte 'Sin ciudad' en NULL real para Power BI
    NULLIF(TRIM(ISNULL(
        PARSENAME(REPLACE(Direccion_Propiedad_Base, ',', '.'), 1),
        'Sin ciudad'
    )), 'Sin ciudad')                                           AS Propiedad_Ciudad,
 
    -- ── DIRECCIÓN DE CORREO DEL DUEÑO ────────────────────────────────────────
    -- OwnerAddress viene en formato "Calle, Ciudad, Estado" (3 partes)
    TRIM(ISNULL(
        PARSENAME(REPLACE(Direccion_Dueno_Base, ',', '.'), 3),
        'Sin dirección'
    ))                                                          AS Dueno_Calle,
    NULLIF(TRIM(ISNULL(
        PARSENAME(REPLACE(Direccion_Dueno_Base, ',', '.'), 2),
        'Sin ciudad'
    )), 'Sin ciudad')                                           AS Dueno_Ciudad,
    NULLIF(TRIM(ISNULL(
        PARSENAME(REPLACE(Direccion_Dueno_Base, ',', '.'), 1),
        'Sin estado'
    )), 'Sin estado')                                           AS Dueno_Estado,
 
    -- [CAMBIO] Tipo de propietario derivado de la comparación de direcciones
    -- Propietario-ocupa → vive en la misma propiedad que vende
    -- Inversionista     → su mailing es distinto a la propiedad vendida
    CASE
        WHEN TRIM(ISNULL(PARSENAME(REPLACE(Direccion_Propiedad_Base, ',', '.'), 2), '')) -- Propiedad Calle
           = TRIM(ISNULL(PARSENAME(REPLACE(Direccion_Dueno_Base,     ',', '.'), 3), '')) -- Dueño calle
         AND TRIM(ISNULL(PARSENAME(REPLACE(Direccion_Propiedad_Base, ',', '.'), 2), '')) <> '' -- Propiedad Calle
             THEN 'Propietario ocupa'
        WHEN Direccion_Dueno_Base IS NULL
          OR TRIM(Direccion_Dueno_Base) = ''
             THEN 'Sin información'
        ELSE 'Inversionista / Arrendador'
    END                                                         AS Tipo_Propietario,
 
    -- ── VACANTE ──────────────────────────────────────────────────────────────
    -- [CAMBIO] Se agrega rama NULL explícita
    CASE
        WHEN Vendido_Como_Vacante IN ('Y', 'YES') THEN 'Sí'
        WHEN Vendido_Como_Vacante IN ('N', 'NO')  THEN 'No'
        WHEN Vendido_Como_Vacante IS NULL          THEN 'No especificado'
        ELSE                                            'No especificado'
    END                                                         AS Es_Vacante,
 
    -- ── REFERENCIA ───────────────────────────────────────────────────────────
    Referencia_Legal
 
FROM CleanBase
WHERE row_num = 1;  -- Elimina duplicados exactos
GO


SELECT * FROM vw_NashvilleHousing_Clean