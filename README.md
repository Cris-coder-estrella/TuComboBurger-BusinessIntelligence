# TuComboBurger-BusinessIntelligence
Proyecto de Business Intelligence desarrollado para Tu ComboBurger, orientado al análisis de ventas, control de inventario y gestión de pérdidas mediante SQL Server 2022, procesos ETL y dashboards interactivos en Power BI.

Descripción del proyecto

Tu ComboBurger es un negocio de comida rápida que genera diariamente información relacionada con ventas, clientes, productos y métodos de pago. Como parte de la gestión operativa, también requiere supervisar el stock disponible, las fechas de vencimiento y las pérdidas ocasionadas por vencimiento, deterioro o baja demanda.

Para atender esta necesidad, se desarrolló una solución de Business Intelligence capaz de integrar, transformar y analizar los datos del negocio mediante un Data Warehouse implementado en SQL Server y visualizaciones desarrolladas en Power BI.

Objetivos

• Analizar el comportamiento de las ventas. • Identificar los productos más vendidos. • Controlar el stock disponible. • Monitorear productos próximos a vencer. • Registrar pérdidas por vencimiento, deterioro o baja demanda. • Apoyar la toma de decisiones mediante dashboards interactivos.

Tecnologías utilizadas

• SQL Server 2022 • T-SQL • ETL (Extract, Transform, Load) • Data Warehouse • Power BI • Apache Spark • Databricks

Arquitectura de la solución

CSV ↓ StagingVentas ↓ VentasTransformadas ↓ Data Warehouse ↓ Power BI

Modelo dimensional

Dimensiones: • Dim_Cliente • Dim_Producto • Dim_Empleado • Dim_Tiempo • Dim_MetodoPago • Dim_ControlProducto

Tablas de hechos: • FACT_VENTAS • FACT_PerdidasProducto

Estructura del proyecto

Proyecto_BI_TuComboBurger

├── 01_Estructura.sql
 ├── 02_ETL.sql
 ├── 03_Carga_DataWarehouse.sql
 ├── Datos_ETL_Tu_Combo_Burges_2025_Limpio_V3.csv
 └── Dashboard_PowerBI.pbix

Indicadores analizados

• Ventas por producto. • Ventas por categoría. • Ventas por método de pago. • Ventas por período. • Productos más vendidos. • Stock disponible por producto. • Productos próximos a vencer. • Pérdidas por vencimiento. • Pérdidas por deterioro. • Pérdidas por baja demanda.

Autor

Cristhofher Andre Jesus Espinoza Benites

Proyecto desarrollado para el curso de Inteligencia de Negocios y Big Data de la Universidad Privada del Norte.
