# TuComboBurger - Business Intelligence y Big Data

Este proyecto desarrolla y evalúa dos soluciones complementarias para el análisis de la información generada por Tu ComboBurger.

## Business Intelligence (BI)

Implementación de un proceso ETL en Microsoft SQL Server 2022, construcción de un Data Warehouse basado en un modelo dimensional compuesto por seis dimensiones (Dim_Cliente, Dim_Producto, Dim_Empleado, Dim_Tiempo, Dim_MetodoPago y Dim_ControlProducto) y dos tablas de hechos (FACT_VENTAS y FACT_PerdidasProducto). La solución incluye dashboards interactivos desarrollados en Power BI.

## Big Data

Implementación de procesos de ingestión, transformación, análisis exploratorio de datos (EDA), agregaciones y procesamiento distribuido mediante Apache Spark y Azure Databricks para el análisis de grandes volúmenes de información.

## Alcance

El proyecto permite analizar ventas, productos, clientes, métodos de pago, stock disponible, fechas de vencimiento y pérdidas ocasionadas por vencimiento, deterioro o baja demanda.

No forma parte del alcance la implementación de un sistema de punto de venta, la gestión completa de proveedores ni la administración integral de inventarios.

## Integrantes

- Cristhofher Andre Jesus Espinoza Benites
- Manuel Antony Gomez Machaca
- Isaias Josue Huertas Espinoza
- Cristina Onofre Chavez
- Luis Fernando Figueroa Cabanillas

## Tecnologías

| Componente | Tecnología | Propósito |
|------------|------------|------------|
| Base de datos y ETL | SQL Server 2022 / SSMS | Extracción, transformación y carga de datos |
| Business Intelligence | Power BI Desktop | Dashboards e indicadores |
| Big Data | Apache Spark / Azure Databricks / PySpark | Procesamiento y análisis de datos |
| Desarrollo | T-SQL y Python | Automatización y análisis |

## Estructura del repositorio

TuComboBurger-BI-BigData/

├── 01_Estructura.sql  
├── 02_ETL.sql  
├── 03_Carga_DataWarehouse.sql  
├── Datos_ETL_Tu_Combo_Burges_2025_Limpio_V3.csv  
├── Dashboard_TuComboBurger.pbix  
├── Capturas/  
└── README.md
