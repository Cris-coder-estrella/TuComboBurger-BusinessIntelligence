# 🍔 TuComboBurger - Business Intelligence

Proyecto de Business Intelligence desarrollado para Tu ComboBurger con SQL Server, ETL y Power BI.

## Objetivo

Implementar una solución de Business Intelligence para analizar ventas, controlar inventario y monitorear pérdidas de productos por vencimiento, deterioro o baja demanda.

## Tecnologías

- SQL Server 2022
- T-SQL
- Power BI
- Apache Spark
- Azure Databricks

## Estructura del proyecto

01_Estructura.sql  
Creación de tablas, dimensiones y hechos.

02_ETL.sql  
Proceso de extracción y transformación de datos.

03_Carga_DataWarehouse.sql  
Carga de datos al Data Warehouse.

Datos_ETL_Tu_Combo_Burges_2025_Limpio_V3.csv  
Archivo fuente utilizado para las pruebas.

## Modelo dimensional

Dimensiones:

- Dim_Cliente
- Dim_Producto
- Dim_Empleado
- Dim_Tiempo
- Dim_MetodoPago
- Dim_ControlProducto

Tablas de hechos:

- FACT_VENTAS
- FACT_PerdidasProducto

## Flujo de datos

CSV
↓
StagingVentas
↓
VentasTransformadas
↓
Data Warehouse
↓
Power BI
