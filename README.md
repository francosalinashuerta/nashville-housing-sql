# 🏠 Análisis de Mercado Inmobiliario — Nashville Housing

## 🎯 Objetivo

Analizar el comportamiento del mercado de viviendas de Nashville entre 2013 y 2016: evolución de precios, perfil de propietarios y comparativa entre ciudades.

---

## 📁 Estructura del repositorio

```
nashville-housing-sql/
│
├── 01_ETL_limpieza.sql                  # Vista principal: limpieza y normalización
├── 02_precios_tendencias.sql            # Evolución anual, mensual y trimestral
├── 03_geografia_ciudades.sql            # Comparativa entre ciudades
├── 04_segmentacion_propietarios.sql     # Propietarios vs inversores
├── 05_resumen_ejecutivo.sql             # KPIs generales y hallazgos clave
└── README.md
```

---

## 🛠️ Stack utilizado

- **SQL Server** — motor de base de datos
- **T-SQL** — CTEs, funciones de ventana, vistas, agregaciones avanzadas

---

## ⚙️ Flujo de trabajo

### Fase 1 — ETL & Limpieza (`01_ETL_limpieza.sql`)
- Creación de vista `vw_NashvilleHousing_Clean` como base de todo el análisis
- Imputación de direcciones faltantes usando el mismo `ParcelID`
- Eliminación de duplicados con `ROW_NUMBER()` sobre 5 columnas de unicidad
- Estandarización de campos: fechas, texto, valores nulos
- Fragmentación de direcciones con `PARSENAME`
- Segmentación de precios por rangos y detección de outliers

### Fase 2 — Precios y Tendencias (`02_precios_tendencias.sql`)
- Evolución anual con variación año a año (`LAG`)
- Serie de tiempo mensual con comparativa mismo mes año anterior
- Análisis de estacionalidad agregado por mes
- Vista trimestral para reportes ejecutivos

### Fase 3 — Geografía y Ciudades (`03_geografia_ciudades.sql`)
- Ranking de ciudades por volumen y precio promedio
- Comparativa de cada ciudad vs promedio general del mercado
- Crecimiento de precio por ciudad entre 2013 y 2016
- Concentración de mercado (top 3 ciudades)

### Fase 4 — Segmentación de Propietarios (`04_segmentacion_propietarios.sql`)
- Distribución: propietario-ocupa vs inversor/arrendador
- Análisis por ciudad y evolución temporal
- Propietarios más activos (inversores repetidos)
- Perfil de propiedades vendidas como vacante

### Fase 5 — Resumen Ejecutivo (`05_resumen_ejecutivo.sql`)
- KPIs generales del proyecto en una sola consulta
- Scorecard comparativo por ciudad
- Consultas puntuales que respaldan cada hallazgo

---

## 💡 Hallazgos principales

**1. Ciclo de auge y corrección**
El precio promedio creció un 63% entre 2013 y 2015, seguido de una corrección del 25% en 2016.

**2. Mercado dominado por inversores**
El 63% de las transacciones correspondió a inversores o arrendadores, no a compradores residenciales.

**3. Mercado concentrado**
Las 3 ciudades principales concentran la mayor parte del volumen de transacciones, con Nashville liderando ampliamente.

---

## 📂 Dataset

- **Fuente:** [Nashville Housing Data — Kaggle](https://www.kaggle.com/datasets/bvanntruong/housing-sql-project)
- **Registros:** +56,000 transacciones inmobiliarias reales
- **Período:** 2013 — 2016
- **Variables:** precio, fecha, dirección, propietario, tipo de venta

---

## ▶️ Cómo ejecutar

1. Importa el dataset en SQL Server como tabla `Nashville Housing` dentro de la base de datos `NashvilleHousing`
2. Ejecuta los scripts en orden numérico — el `01_ETL` debe ejecutarse primero ya que crea la vista base
3. Los scripts del 02 al 05 dependen de `vw_NashvilleHousing_Clean`

```sql
-- Orden de ejecución
01_ETL_limpieza.sql              -- Crea la vista base
02_precios_tendencias.sql        -- Análisis de precios
03_geografia_ciudades.sql        -- Análisis geográfico
04_segmentacion_propietarios.sql -- Segmentación
05_resumen_ejecutivo.sql         -- KPIs finales
```

---

*Proyecto de análisis de datos con SQL — portafolio personal*
