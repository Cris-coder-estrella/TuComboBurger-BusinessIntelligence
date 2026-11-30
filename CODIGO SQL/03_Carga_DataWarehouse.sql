/*====================================================================
  ARCHIVO : 03_Carga_DataWarehouse.sql
  PROYECTO: TuComboBurger - BD_COMBO
  OBJETIVO: Cargar dimensiones y tablas de hechos del modelo corregido.
  MODELO  : Dim_Producto se conecta directamente con FACT_VENTAS
            y FACT_PerdidasProducto.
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
    WHERE nombreArchivo = @NombreArchivo
      AND estado = 'ETL_OK';

    IF @IdCarga IS NULL
        THROW 50010, 'El archivo no existe o el ETL no termino correctamente.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        /* 1. Dim_Cliente */
        INSERT INTO dbo.Dim_Cliente (nombreCliente)
        SELECT DISTINCT VT.cliente
        FROM dbo.VentasTransformadas VT
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
          (
              SELECT 1 FROM dbo.Dim_Cliente DC
              WHERE DC.nombreCliente = VT.cliente
          );

        /* 2. Dim_Producto: insertar productos nuevos */
        ;WITH ProductoActual AS
        (
            SELECT *,
                   ROW_NUMBER() OVER
                   (
                       PARTITION BY producto,categoria
                       ORDER BY fecha DESC,id_venta DESC
                   ) AS rn
            FROM dbo.VentasTransformadas
            WHERE idCarga = @IdCarga
        )
        INSERT INTO dbo.Dim_Producto
            (nombreProducto,precio,categoria,disponibilidad,StockActual,FechaVencimiento)
        SELECT PA.producto,PA.precio_unitario,PA.categoria,'Disponible',
               ISNULL(PA.stock_actual,0),PA.fecha_vencimiento
        FROM ProductoActual PA
        WHERE PA.rn = 1
          AND NOT EXISTS
          (
              SELECT 1 FROM dbo.Dim_Producto DP
              WHERE DP.nombreProducto = PA.producto
                AND DP.categoria = PA.categoria
          );

        /* Actualizar precio y estado de inventario desde la misma fila más reciente */
        ;WITH ProductoActual AS
        (
            SELECT producto,categoria,precio_unitario,stock_actual,fecha_vencimiento,
                   ROW_NUMBER() OVER
                   (
                       PARTITION BY producto,categoria
                       ORDER BY fecha DESC,id_venta DESC
                   ) AS rn
            FROM dbo.VentasTransformadas
            WHERE idCarga = @IdCarga
        )
        UPDATE DP
        SET DP.precio = PA.precio_unitario,
            DP.StockActual = ISNULL(PA.stock_actual,0),
            DP.FechaVencimiento = PA.fecha_vencimiento
        FROM dbo.Dim_Producto DP
        INNER JOIN ProductoActual PA
            ON PA.producto = DP.nombreProducto
           AND PA.categoria = DP.categoria
           AND PA.rn = 1;

        /* 3. Dim_Empleado */
        INSERT INTO dbo.Dim_Empleado (nombreEmpleado,cargo,turno)
        SELECT DISTINCT VT.empleado,'Atencion y ventas','Variable'
        FROM dbo.VentasTransformadas VT
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
          (
              SELECT 1 FROM dbo.Dim_Empleado DE
              WHERE DE.nombreEmpleado = VT.empleado
          );

        /* 4. Dim_Tiempo: fechas de ventas y fechas de pérdidas */
        ;WITH Fechas AS
        (
            SELECT fecha AS Fecha
            FROM dbo.VentasTransformadas
            WHERE idCarga = @IdCarga

            UNION

            SELECT fecha_perdida
            FROM dbo.VentasTransformadas
            WHERE idCarga = @IdCarga
              AND fecha_perdida IS NOT NULL
        )
        INSERT INTO dbo.Dim_Tiempo (Fecha,Dia,Mes,NombreMes,Anio)
        SELECT F.Fecha,DAY(F.Fecha),MONTH(F.Fecha),
               CASE MONTH(F.Fecha)
                   WHEN 1 THEN 'Enero' WHEN 2 THEN 'Febrero'
                   WHEN 3 THEN 'Marzo' WHEN 4 THEN 'Abril'
                   WHEN 5 THEN 'Mayo' WHEN 6 THEN 'Junio'
                   WHEN 7 THEN 'Julio' WHEN 8 THEN 'Agosto'
                   WHEN 9 THEN 'Septiembre' WHEN 10 THEN 'Octubre'
                   WHEN 11 THEN 'Noviembre' WHEN 12 THEN 'Diciembre'
               END,
               YEAR(F.Fecha)
        FROM Fechas F
        WHERE NOT EXISTS
        (
            SELECT 1 FROM dbo.Dim_Tiempo DT
            WHERE DT.Fecha = F.Fecha
        );

        /* 5. Dim_MetodoPago */
        INSERT INTO dbo.Dim_MetodoPago (metodoPago)
        SELECT DISTINCT VT.metodo_pago
        FROM dbo.VentasTransformadas VT
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
          (
              SELECT 1 FROM dbo.Dim_MetodoPago DM
              WHERE DM.metodoPago = VT.metodo_pago
          );

        /* 6. FACT_VENTAS */
        INSERT INTO dbo.FACT_VENTAS
        (
            idCarga,anioArchivo,idVentaOrigen,idCliente,idProducto,idEmpleado,
            idTiempo,idMetodoPago,Cantidad_Vendida,Precio_Unitario,Subtotal_Venta
        )
        SELECT VT.idCarga,VT.anioArchivo,VT.id_venta,
               DC.idCliente,DP.idProducto,DE.idEmpleado,DT.idTiempo,
               DM.idMetodoPagoDim,VT.cantidad,VT.precio_unitario,VT.subtotal
        FROM dbo.VentasTransformadas VT
        INNER JOIN dbo.Dim_Cliente DC
            ON DC.nombreCliente = VT.cliente
        INNER JOIN dbo.Dim_Producto DP
            ON DP.nombreProducto = VT.producto
           AND DP.categoria = VT.categoria
        INNER JOIN dbo.Dim_Empleado DE
            ON DE.nombreEmpleado = VT.empleado
        INNER JOIN dbo.Dim_Tiempo DT
            ON DT.Fecha = VT.fecha
        INNER JOIN dbo.Dim_MetodoPago DM
            ON DM.metodoPago = VT.metodo_pago
        WHERE VT.idCarga = @IdCarga
          AND NOT EXISTS
          (
              SELECT 1 FROM dbo.FACT_VENTAS FV
              WHERE FV.idCarga = VT.idCarga
                AND FV.idVentaOrigen = VT.id_venta
          );

        SET @RegistrosFact = @@ROWCOUNT;

        /* 7. FACT_PerdidasProducto: relación directa con Dim_Producto */
        INSERT INTO dbo.FACT_PerdidasProducto
        (
            idProducto,FechaPerdida,CantidadPerdida,Motivo,
            idCarga,idVentaOrigen
        )
        SELECT DP.idProducto,VT.fecha_perdida,
               VT.cantidad_perdida,VT.motivo,VT.idCarga,VT.id_venta
        FROM dbo.VentasTransformadas VT
        INNER JOIN dbo.Dim_Producto DP
            ON DP.nombreProducto = VT.producto
           AND DP.categoria = VT.categoria
        WHERE VT.idCarga = @IdCarga
          AND VT.fecha_perdida IS NOT NULL
          AND VT.cantidad_perdida > 0
          AND VT.motivo IS NOT NULL
          AND NOT EXISTS
          (
              SELECT 1
              FROM dbo.FACT_PerdidasProducto FP
              WHERE FP.idCarga = VT.idCarga
                AND FP.idVentaOrigen = VT.id_venta
          );

        UPDATE dbo.Control_Cargas
        SET fechaFin = SYSDATETIME(),
            registrosFact = @RegistrosFact,
            estado = 'COMPLETADO',
            mensaje = 'Ventas, inventario y perdidas cargados correctamente.'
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
        SET fechaFin = SYSDATETIME(),
            estado = 'ERROR',
            mensaje = ERROR_MESSAGE()
        WHERE idCarga = @IdCarga;

        THROW;
    END CATCH
END
GO

/* Procedimiento general para procesar un archivo anual */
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

/* EJEMPLO DE EJECUCION:
EXEC dbo.usp_Ejecutar_CargaAnual
    @NombreArchivo = 'Datos_ETL_Tu_Combo_Burges_2025_Limpio_V3.csv',
    @AnioArchivo = 2025,
    @CarpetaETL = 'C:\ETL\';
*/
