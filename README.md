# TuComboBurger - Business Intelligence y Big Data

## Descripción del proyecto

Este proyecto desarrolla una solución integrada de Business Intelligence y Big Data para Tu ComboBurger, orientada al análisis de ventas, control de inventario y monitoreo de pérdidas de productos.

La solución combina procesos ETL en SQL Server, un Data Warehouse basado en modelado dimensional, dashboards interactivos en Power BI y análisis de datos mediante Apache Spark y Databricks.

---

## Objetivos

- Analizar el comportamiento de las ventas.
- Monitorear el stock disponible de productos.
- Identificar productos próximos a vencer.
- Analizar pérdidas ocasionadas por vencimiento, deterioro o baja demanda.
- Evaluar el uso de tecnologías Big Data para el procesamiento y análisis de datos.

---

## Tecnologías utilizadas

| Componente | Tecnología |
|------------|------------|
| Base de datos | SQL Server 2022 |
| ETL | T-SQL |
| Data Warehouse | SQL Server |
| Visualización | Power BI |
| Big Data | Apache Spark |
| Plataforma Big Data | Databricks |
| Lenguaje | PySpark |

---

## Estructura del repositorio

```text
TuComboBurger-BI-BigData
│
├── ARCHIVOS (CSV)
│   ├── Datos_ETL_Tu_Combo_Burges_2025_Limpio_V3.csv
│   ├── Datos_ETL_Tu_Combo_Burges_2026_Limpio_V3.csv
│   └── Datos_ETL_Tu_Combo_Burges_2027_Limpio_V3.csv
│
├── BIG DATA
│   ├── 5.3_BD.html
│   └── Archivo CSV Databricks
│
├── CODIGO SQL
│   ├── 01_Estructura.sql
│   ├── 02_ETL.sql
│   └── 03_Carga_DataWarehouse.sql
│
├── DASHBOARD
│   ├── BI NUEVO.pbix
│   └── TuComboBurger_BI.pbix
│
├── EXPERIMENTOS
│   ├── Experimento SQL - Cargas Incrementales
│   ├── Experimento Databricks - Aumento de Volumen
│   ├── Experimento Databricks - Calidad de Datos
│   ├── Experimento Databricks - Número de Particiones
│   └── Experimento Databricks - Ventas e Inventario
│
├── Evidencias
│   ├── E-01_Validacion_Calidad_Datos.png
│   ├── E-02_DataMart_SQL.png
│   ├── E-03_Dataset_Sintetico_12487_Registros.png
│   ├── E-04_Diseno_Experimental.png
│   ├── E-05_Modelo_Estrella.png
│   ├── E-06_ETL_SQL.png
│   ├── E-07_Dashboard_Resumen_Ventas.png
│   ├── E-08_Dashboard_Clientes_Operacion.png
│   ├── E-09_Reconciliacion_Modelo.png
│   └── E-10_Transformacion_ETL.png
│
├── MANUAL DE INSTRUCCIONES
│   └── Guia del manual de instrucciones.pdf
│
└── README.md
```

---

## Datasets utilizados

El proyecto utiliza archivos CSV como fuente principal de información, los cuales contienen datos relacionados con ventas, clientes, productos, métodos de pago, inventario y pérdidas de productos.

### Archivos disponibles

- Datos_ETL_Tu_Combo_Burges_2025_Limpio_V3.csv
- Datos_ETL_Tu_Combo_Burges_2026_Limpio_V3.csv
- Datos_ETL_Tu_Combo_Burges_2027_Limpio_V3.csv

Cada archivo contiene información histórica correspondiente a un año de operación.

---

## Procedimiento de ejecución

### 1. Crear la estructura de la base de datos

Ejecutar el archivo:

```sql
01_Estructura.sql
```

Este script crea:

- Control_Cargas
- StagingVentas
- VentasTransformadas
- Dim_Cliente
- Dim_Producto
- Dim_Empleado
- Dim_Tiempo
- Dim_MetodoPago
- Dim_ControlProducto
- FACT_VENTAS
- FACT_PerdidasProducto

---

### 2. Crear el proceso ETL

Ejecutar:

```sql
02_ETL.sql
```

Este script genera el procedimiento:

```sql
dbo.usp_ETL_CargarArchivo
```

---

### 3. Crear los procedimientos del Data Warehouse

Ejecutar:

```sql
03_Carga_DataWarehouse.sql
```

Este script genera:

```sql
dbo.usp_Cargar_DataWarehouse
```

y

```sql
dbo.usp_Ejecutar_CargaAnual
```

---

### 4. Copiar los archivos CSV

Ubicar los archivos CSV en:

```text
C:\ETL\
```

Ejemplo:

```text
C:\ETL\Datos_ETL_Tu_Combo_Burges_2025_Limpio_V3.csv
C:\ETL\Datos_ETL_Tu_Combo_Burges_2026_Limpio_V3.csv
C:\ETL\Datos_ETL_Tu_Combo_Burges_2027_Limpio_V3.csv
```

---

### 5. Ejecutar una carga anual

Ejemplo para 2025:

```sql
EXEC dbo.usp_Ejecutar_CargaAnual
    @NombreArchivo = 'Datos_ETL_Tu_Combo_Burges_2025_Limpio_V3.csv',
    @AnioArchivo = 2025,
    @CarpetaETL = 'C:\ETL\';
```

Ejemplo para 2026:

```sql
EXEC dbo.usp_Ejecutar_CargaAnual
    @NombreArchivo = 'Datos_ETL_Tu_Combo_Burges_2026_Limpio_V3.csv',
    @AnioArchivo = 2026,
    @CarpetaETL = 'C:\ETL\';
```

Ejemplo para 2027:

```sql
EXEC dbo.usp_Ejecutar_CargaAnual
    @NombreArchivo = 'Datos_ETL_Tu_Combo_Burges_2027_Limpio_V3.csv',
    @AnioArchivo = 2027,
    @CarpetaETL = 'C:\ETL\';
```

---

## Solución Big Data

La solución Big Data fue desarrollada utilizando Databricks, Apache Spark y PySpark.

Las actividades realizadas incluyen:

- Carga de datasets en Databricks.
- Procesamiento mediante DataFrames.
- Limpieza y validación de datos.
- Agrupaciones y consultas analíticas.
- Generación de visualizaciones.
- Análisis de ventas, métodos de pago e inventario.
- Evaluación del comportamiento de Spark mediante experimentos.

---

## Experimentos realizados

### SQL Server

- Validación de cargas incrementales del Data Warehouse.

### Databricks y Apache Spark

- Evaluación del rendimiento ante el aumento del volumen de datos.
- Influencia del número de particiones en Apache Spark.
- Evaluación de la calidad de datos mediante PySpark.
- Análisis de ventas, inventario y pérdidas mediante Databricks.

---

## Dashboards desarrollados

La solución BI incorpora dashboards en Power BI orientados a:

- Resumen general de ventas.
- Análisis de clientes.
- Métodos de pago.
- Inventario de productos.
- Productos próximos a vencer.
- Pérdidas por vencimiento, deterioro y baja demanda.

---

## Evidencias

La carpeta **Evidencias** contiene capturas y pruebas asociadas a:

- Proceso ETL.
- Modelo dimensional.
- Data Warehouse.
- Dashboards Power BI.
- Calidad de datos.
- Procesamiento Big Data.
- Resultados de los experimentos.

---

## Manual de usuario

La carpeta **MANUAL DE INSTRUCCIONES** contiene la guía de uso de la solución, incluyendo los procedimientos necesarios para ejecutar el ETL, cargar nuevos datasets y consultar los dashboards generados.

---

## Integrantes

- Cristhofher Andre Jesus Espinoza Benites
- Manuel Antony Gomez Machaca
- Isaias Josue Huertas Espinoza
- Cristina Onofre Chavez
- Luis Fernando Figueroa Cabanillas

---

## Universidad

Universidad Privada del Norte (UPN)

Curso: BASE DE DATOS AVAN. Y BIG DATA
