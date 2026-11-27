/*====================================================================
  ARCHIVO : 01_Estructura.sql
  PROYECTO: BD_COMBO V4 - MODELO FINAL
  USO     : Ejecutar una sola vez en una base nueva.
  OBJETIVO: Crear tablas para ventas, control de productos y perdidas.
====================================================================*/

USE master;
GO

IF DB_ID('BD_COMBO') IS NULL
BEGIN
    CREATE DATABASE BD_COMBO;
    PRINT 'Base de datos BD_COMBO creada.';
END
ELSE
BEGIN
    PRINT 'La base de datos BD_COMBO ya existe.';
END
GO

USE BD_COMBO;
GO

/* 1. Control de archivos procesados */
IF OBJECT_ID('dbo.Control_Cargas', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Control_Cargas
    (
        idCarga             INT IDENTITY(1,1) PRIMARY KEY,
        nombreArchivo       VARCHAR(255) NOT NULL UNIQUE,
        rutaArchivo         VARCHAR(500) NOT NULL,
        anioArchivo         INT NOT NULL,
        fechaInicio         DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
        fechaFin            DATETIME2(0) NULL,
        registrosStaging    INT NOT NULL DEFAULT 0,
        registrosValidos    INT NOT NULL DEFAULT 0,
        registrosRechazados INT NOT NULL DEFAULT 0,
        registrosFact       INT NOT NULL DEFAULT 0,
        estado              VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE',
        mensaje             VARCHAR(1000) NULL,
        CONSTRAINT CK_Control_Cargas_Anio CHECK (anioArchivo BETWEEN 2000 AND 2100),
        CONSTRAINT CK_Control_Cargas_Estado
            CHECK (estado IN ('PENDIENTE','ETL_OK','COMPLETADO','ERROR'))
    );
END
GO

/* 2. Staging: las 15 columnas llegan como texto desde un solo CSV */
IF OBJECT_ID('dbo.StagingVentas', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.StagingVentas
    (
        id_venta         VARCHAR(20)  NULL,
        fecha            VARCHAR(20)  NULL,
        cliente          VARCHAR(100) NULL,
        producto         VARCHAR(100) NULL,
        categoria        VARCHAR(50)  NULL,
        cantidad         VARCHAR(20)  NULL,
        precio_unitario  VARCHAR(20)  NULL,
        subtotal         VARCHAR(20)  NULL,
        metodo_pago      VARCHAR(30)  NULL,
        empleado         VARCHAR(100) NULL,
        stock_actual     VARCHAR(20)  NULL,
        fecha_vencimiento VARCHAR(20) NULL,
        fecha_perdida    VARCHAR(20)  NULL,
        cantidad_perdida VARCHAR(20)  NULL,
        motivo           VARCHAR(50)  NULL
    );
END
GO

/* 3. Datos limpios y transformados */
IF OBJECT_ID('dbo.VentasTransformadas', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.VentasTransformadas
    (
        idCarga           INT NOT NULL,
        anioArchivo       INT NOT NULL,
        id_venta          INT NOT NULL,
        fecha             DATE NOT NULL,
        cliente           VARCHAR(100) NOT NULL,
        producto          VARCHAR(100) NOT NULL,
        categoria         VARCHAR(50) NOT NULL,
        cantidad          INT NOT NULL,
        precio_unitario   DECIMAL(10,2) NOT NULL,
        subtotal          DECIMAL(10,2) NOT NULL,
        metodo_pago       VARCHAR(30) NOT NULL,
        empleado          VARCHAR(100) NOT NULL,
        stock_actual      INT NULL,
        fecha_vencimiento DATE NULL,
        fecha_perdida     DATE NULL,
        cantidad_perdida  INT NULL,
        motivo            VARCHAR(50) NULL,
        CONSTRAINT PK_VentasTransformadas PRIMARY KEY (idCarga,id_venta),
        CONSTRAINT FK_VentasTransformadas_Carga
            FOREIGN KEY (idCarga) REFERENCES dbo.Control_Cargas(idCarga),
        CONSTRAINT CK_VentasTransformadas_Cantidad CHECK (cantidad > 0),
        CONSTRAINT CK_VentasTransformadas_Precio CHECK (precio_unitario > 0),
        CONSTRAINT CK_VentasTransformadas_Subtotal CHECK (subtotal > 0)
    );
END
GO

/* 4. Dimensiones existentes */
IF OBJECT_ID('dbo.Dim_Cliente', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_Cliente
    (
        idCliente INT IDENTITY(1,1) PRIMARY KEY,
        nombreCliente VARCHAR(100) NOT NULL UNIQUE
    );
END
GO

IF OBJECT_ID('dbo.Dim_Producto', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_Producto
    (
        idProducto INT IDENTITY(1,1) PRIMARY KEY,
        nombreProducto VARCHAR(100) NOT NULL,
        precio DECIMAL(10,2) NOT NULL,
        categoria VARCHAR(50) NOT NULL,
        disponibilidad VARCHAR(20) NOT NULL DEFAULT 'Disponible',
        CONSTRAINT UQ_Dim_Producto UNIQUE (nombreProducto,categoria)
    );
END
GO

IF OBJECT_ID('dbo.Dim_Empleado', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_Empleado
    (
        idEmpleado INT IDENTITY(1,1) PRIMARY KEY,
        nombreEmpleado VARCHAR(100) NOT NULL UNIQUE,
        cargo VARCHAR(50) NOT NULL DEFAULT 'Atencion y ventas',
        turno VARCHAR(30) NOT NULL DEFAULT 'Variable'
    );
END
GO

IF OBJECT_ID('dbo.Dim_Tiempo', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_Tiempo
    (
        idTiempo INT IDENTITY(1,1) PRIMARY KEY,
        Fecha DATE NOT NULL UNIQUE,
        Dia INT NOT NULL,
        Mes INT NOT NULL,
        NombreMes VARCHAR(20) NOT NULL,
        Anio INT NOT NULL
    );
END
GO

IF OBJECT_ID('dbo.Dim_MetodoPago', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_MetodoPago
    (
        idMetodoPagoDim INT IDENTITY(1,1) PRIMARY KEY,
        metodoPago VARCHAR(30) NOT NULL UNIQUE
    );
END
GO

/* 5. Nueva dimension de control de productos */
IF OBJECT_ID('dbo.Dim_ControlProducto', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_ControlProducto
    (
        idControlProducto INT IDENTITY(1,1) PRIMARY KEY,
        idProducto INT NOT NULL UNIQUE,
        StockActual INT NOT NULL,
        FechaVencimiento DATE NOT NULL,
        CONSTRAINT FK_ControlProducto_Producto
            FOREIGN KEY (idProducto) REFERENCES dbo.Dim_Producto(idProducto),
        CONSTRAINT CK_ControlProducto_Stock CHECK (StockActual >= 0)
    );
END
GO

/* 6. Tabla de hechos de ventas */
IF OBJECT_ID('dbo.FACT_VENTAS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FACT_VENTAS
    (
        idFactVenta INT IDENTITY(1,1) PRIMARY KEY,
        idCarga INT NOT NULL,
        anioArchivo INT NOT NULL,
        idVentaOrigen INT NOT NULL,
        idCliente INT NOT NULL,
        idProducto INT NOT NULL,
        idEmpleado INT NOT NULL,
        idTiempo INT NOT NULL,
        idMetodoPago INT NOT NULL,
        Cantidad_Vendida INT NOT NULL,
        Precio_Unitario DECIMAL(10,2) NOT NULL,
        Subtotal_Venta DECIMAL(10,2) NOT NULL,
        CONSTRAINT UQ_FACT_VENTAS UNIQUE (idCarga,idVentaOrigen),
        CONSTRAINT FK_FACT_VENTAS_Carga FOREIGN KEY (idCarga) REFERENCES dbo.Control_Cargas(idCarga),
        CONSTRAINT FK_FACT_VENTAS_Cliente FOREIGN KEY (idCliente) REFERENCES dbo.Dim_Cliente(idCliente),
        CONSTRAINT FK_FACT_VENTAS_Producto FOREIGN KEY (idProducto) REFERENCES dbo.Dim_Producto(idProducto),
        CONSTRAINT FK_FACT_VENTAS_Empleado FOREIGN KEY (idEmpleado) REFERENCES dbo.Dim_Empleado(idEmpleado),
        CONSTRAINT FK_FACT_VENTAS_Tiempo FOREIGN KEY (idTiempo) REFERENCES dbo.Dim_Tiempo(idTiempo),
        CONSTRAINT FK_FACT_VENTAS_MetodoPago FOREIGN KEY (idMetodoPago) REFERENCES dbo.Dim_MetodoPago(idMetodoPagoDim)
    );
END
GO

/* 7. Nueva tabla de hechos de perdidas
   Relacion final: Dim_ControlProducto (1) -> (N) FACT_PerdidasProducto */
IF OBJECT_ID('dbo.FACT_PerdidasProducto', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FACT_PerdidasProducto
    (
        idPerdida INT IDENTITY(1,1) PRIMARY KEY,
        idControlProducto INT NOT NULL,
        FechaPerdida DATE NOT NULL,
        CantidadPerdida INT NOT NULL,
        Motivo VARCHAR(50) NOT NULL,

        CONSTRAINT FK_Perdidas_ControlProducto
            FOREIGN KEY (idControlProducto)
            REFERENCES dbo.Dim_ControlProducto(idControlProducto),

        CONSTRAINT CK_PerdidasProducto_Cantidad
            CHECK (CantidadPerdida > 0),

        CONSTRAINT CK_PerdidasProducto_Motivo
            CHECK (Motivo IN ('Vencimiento','Deterioro','Baja Demanda')),

        CONSTRAINT UQ_PerdidasProducto
            UNIQUE (idControlProducto,FechaPerdida,CantidadPerdida,Motivo)
    );
END
GO

PRINT 'Estructura BD_COMBO V4 creada correctamente.';
GO
