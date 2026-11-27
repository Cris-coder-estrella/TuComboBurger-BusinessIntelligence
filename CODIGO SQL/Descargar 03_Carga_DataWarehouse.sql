/*====================================================================
  ARCHIVO : 03_Carga_DataWarehouse.sql
  PROYECTO: BD_COMBO V4 - MODELO FINAL
  USO     : Ejecutar una vez para crear los procedimientos de carga.
====================================================================*/

USE BD_COMBO;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cargar_DataWarehouse
    @NombreArchivo VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @IdCarga INT;
    DECLARE @RegistrosFact INT = 0;

    SELECT @IdCarga = idCarga
    FROM dbo.Control_Cargas
    WHERE nombreArchivo = @NombreArchivo AND estado = 'ETL_OK';

    IF @IdCarga IS NULL
        THROW 50010, 'El archivo no existe o el ETL no termino correctamente.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        /* 1. Dimensiones principales */
        INSERT INTO dbo.Dim_Cliente (nombreCliente)
        SELECT DISTINCT VT.cliente
        FROM dbo.VentasTransformadas VT
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
              (SELECT 1 FROM dbo.Dim_Cliente DC WHERE DC.nombreCliente = VT.cliente);

        INSERT INTO dbo.Dim_Producto (nombreProducto,precio,categoria,disponibilidad)
        SELECT VT.producto,MAX(VT.precio_unitario),VT.categoria,'Disponible'
        FROM dbo.VentasTransformadas VT
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
              (SELECT 1 FROM dbo.Dim_Producto DP
               WHERE DP.nombreProducto = VT.producto AND DP.categoria = VT.categoria)
        GROUP BY VT.producto,VT.categoria;

        UPDATE DP
        SET DP.precio = X.precioActual
        FROM dbo.Dim_Producto DP
        INNER JOIN
        (
            SELECT producto,categoria,MAX(precio_unitario) AS precioActual
            FROM dbo.VentasTransformadas
            WHERE idCarga = @IdCarga
            GROUP BY producto,categoria
        ) X ON X.producto = DP.nombreProducto AND X.categoria = DP.categoria;

        INSERT INTO dbo.Dim_Empleado (nombreEmpleado,cargo,turno)
        SELECT DISTINCT VT.empleado,'Atencion y ventas','Variable'
        FROM dbo.VentasTransformadas VT
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
              (SELECT 1 FROM dbo.Dim_Empleado DE WHERE DE.nombreEmpleado = VT.empleado);

        INSERT INTO dbo.Dim_Tiempo (Fecha,Dia,Mes,NombreMes,Anio)
        SELECT DISTINCT VT.fecha,DAY(VT.fecha),MONTH(VT.fecha),
            CASE MONTH(VT.fecha)
                WHEN 1 THEN 'Enero' WHEN 2 THEN 'Febrero' WHEN 3 THEN 'Marzo'
                WHEN 4 THEN 'Abril' WHEN 5 THEN 'Mayo' WHEN 6 THEN 'Junio'
                WHEN 7 THEN 'Julio' WHEN 8 THEN 'Agosto' WHEN 9 THEN 'Septiembre'
                WHEN 10 THEN 'Octubre' WHEN 11 THEN 'Noviembre' WHEN 12 THEN 'Diciembre'
            END,
            YEAR(VT.fecha)
        FROM dbo.VentasTransformadas VT
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
              (SELECT 1 FROM dbo.Dim_Tiempo DT WHERE DT.Fecha = VT.fecha);

        INSERT INTO dbo.Dim_MetodoPago (metodoPago)
        SELECT DISTINCT VT.metodo_pago
        FROM dbo.VentasTransformadas VT
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
              (SELECT 1 FROM dbo.Dim_MetodoPago DM WHERE DM.metodoPago = VT.metodo_pago);

        /* 2. FACT_VENTAS */
        INSERT INTO dbo.FACT_VENTAS
        (
            idCarga,anioArchivo,idVentaOrigen,idCliente,idProducto,idEmpleado,
            idTiempo,idMetodoPago,Cantidad_Vendida,Precio_Unitario,Subtotal_Venta
        )
        SELECT VT.idCarga,VT.anioArchivo,VT.id_venta,DC.idCliente,DP.idProducto,
               DE.idEmpleado,DT.idTiempo,DM.idMetodoPagoDim,VT.cantidad,
               VT.precio_unitario,VT.subtotal
        FROM dbo.VentasTransformadas VT
        INNER JOIN dbo.Dim_Cliente DC ON DC.nombreCliente = VT.cliente
        INNER JOIN dbo.Dim_Producto DP
            ON DP.nombreProducto = VT.producto AND DP.categoria = VT.categoria
        INNER JOIN dbo.Dim_Empleado DE ON DE.nombreEmpleado = VT.empleado
        INNER JOIN dbo.Dim_Tiempo DT ON DT.Fecha = VT.fecha
        INNER JOIN dbo.Dim_MetodoPago DM ON DM.metodoPago = VT.metodo_pago
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
              (SELECT 1 FROM dbo.FACT_VENTAS FV
               WHERE FV.idCarga = VT.idCarga AND FV.idVentaOrigen = VT.id_venta);

        SET @RegistrosFact = @@ROWCOUNT;

        /* 3. Dim_ControlProducto: un control actual por producto */
        ;WITH ControlActual AS
        (
            SELECT DP.idProducto,
                   MAX(VT.stock_actual) AS StockActual,
                   MAX(VT.fecha_vencimiento) AS FechaVencimiento
            FROM dbo.VentasTransformadas VT
            INNER JOIN dbo.Dim_Producto DP
                ON DP.nombreProducto = VT.producto AND DP.categoria = VT.categoria
            WHERE VT.idCarga = @IdCarga
            GROUP BY DP.idProducto
        )
        UPDATE CP
        SET CP.StockActual = CA.StockActual,
            CP.FechaVencimiento = CA.FechaVencimiento
        FROM dbo.Dim_ControlProducto CP
        INNER JOIN ControlActual CA ON CA.idProducto = CP.idProducto;

        ;WITH ControlActual AS
        (
            SELECT DP.idProducto,
                   MAX(VT.stock_actual) AS StockActual,
                   MAX(VT.fecha_vencimiento) AS FechaVencimiento
            FROM dbo.VentasTransformadas VT
            INNER JOIN dbo.Dim_Producto DP
                ON DP.nombreProducto = VT.producto AND DP.categoria = VT.categoria
            WHERE VT.idCarga = @IdCarga
            GROUP BY DP.idProducto
        )
        INSERT INTO dbo.Dim_ControlProducto (idProducto,StockActual,FechaVencimiento)
        SELECT CA.idProducto,CA.StockActual,CA.FechaVencimiento
        FROM ControlActual CA
        WHERE NOT EXISTS
            (SELECT 1 FROM dbo.Dim_ControlProducto CP WHERE CP.idProducto = CA.idProducto);

        /* 4. FACT_PerdidasProducto
           La tabla de hechos se relaciona con Dim_ControlProducto
           mediante idControlProducto. */
        INSERT INTO dbo.FACT_PerdidasProducto
        (
            idControlProducto,
            FechaPerdida,
            CantidadPerdida,
            Motivo
        )
        SELECT DISTINCT
            CP.idControlProducto,
            VT.fecha_perdida,
            VT.cantidad_perdida,
            VT.motivo
        FROM dbo.VentasTransformadas VT
        INNER JOIN dbo.Dim_Producto DP
            ON DP.nombreProducto = VT.producto
           AND DP.categoria = VT.categoria
        INNER JOIN dbo.Dim_ControlProducto CP
            ON CP.idProducto = DP.idProducto
        WHERE VT.idCarga = @IdCarga
          AND VT.fecha_perdida IS NOT NULL
          AND VT.cantidad_perdida > 0
          AND VT.motivo IS NOT NULL
          AND NOT EXISTS
          (
              SELECT 1
              FROM dbo.FACT_PerdidasProducto FP
              WHERE FP.idControlProducto = CP.idControlProducto
                AND FP.FechaPerdida = VT.fecha_perdida
                AND FP.CantidadPerdida = VT.cantidad_perdida
                AND FP.Motivo = VT.motivo
          );

        UPDATE dbo.Control_Cargas
        SET fechaFin = SYSDATETIME(),
            registrosFact = @RegistrosFact,
            estado = 'COMPLETADO',
            mensaje = 'Ventas, control de productos y perdidas cargados correctamente.'
        WHERE idCarga = @IdCarga;

        COMMIT TRANSACTION;

        SELECT idCarga,nombreArchivo,anioArchivo,registrosStaging,
               registrosValidos,registrosRechazados,registrosFact,
               estado,fechaInicio,fechaFin,mensaje
        FROM dbo.Control_Cargas
        WHERE idCarga = @IdCarga;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;

        UPDATE dbo.Control_Cargas
        SET fechaFin = SYSDATETIME(), estado = 'ERROR', mensaje = ERROR_MESSAGE()
        WHERE idCarga = @IdCarga;

        THROW;
    END CATCH
END
GO

/* Procedimiento general para procesar un nuevo archivo anual */
CREATE OR ALTER PROCEDURE dbo.usp_Ejecutar_CargaAnual
    @NombreArchivo VARCHAR(255),
    @AnioArchivo INT,
    @CarpetaETL VARCHAR(400) = 'C:\ETL\'
AS
BEGIN
    SET NOCOUNT ON;

    EXEC dbo.usp_ETL_CargarArchivo
        @NombreArchivo = @NombreArchivo,
        @AnioArchivo = @AnioArchivo,
        @CarpetaETL = @CarpetaETL;

    EXEC dbo.usp_Cargar_DataWarehouse
        @NombreArchivo = @NombreArchivo;
END
GO

PRINT 'Procedimientos del Data Warehouse creados correctamente.';
GO


EXEC dbo.usp_Ejecutar_CargaAnual
    @NombreArchivo = 'Datos_ETL_Tu_Combo_Burges_2025_Limpio_V3.csv',
    @AnioArchivo = 2025,
    @CarpetaETL = 'C:\ETL\';


