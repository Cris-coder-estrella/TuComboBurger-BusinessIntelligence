/*====================================================================
  ARCHIVO : 02_ETL.sql
  PROYECTO: BD_COMBO V4 - MODELO FINAL
  USO     : Ejecutar una vez para crear el procedimiento ETL.
  NOTA    : El CSV debe tener 15 columnas separadas por punto y coma.
====================================================================*/

USE BD_COMBO;
GO

CREATE OR ALTER PROCEDURE dbo.usp_ETL_CargarArchivo
    @NombreArchivo VARCHAR(255),
    @AnioArchivo INT,
    @CarpetaETL VARCHAR(400) = 'C:\ETL\'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @IdCarga INT;
    DECLARE @RutaCompleta VARCHAR(700);
    DECLARE @SQL NVARCHAR(MAX);
    DECLARE @RegistrosStaging INT = 0;
    DECLARE @RegistrosValidos INT = 0;
    DECLARE @RegistrosRechazados INT = 0;

    IF @AnioArchivo NOT BETWEEN 2000 AND 2100
        THROW 50001, 'El anio del archivo no es valido.', 1;

    IF RIGHT(LOWER(@NombreArchivo),4) <> '.csv'
        THROW 50002, 'El archivo debe tener extension .csv.', 1;

    IF EXISTS
    (
        SELECT 1 FROM dbo.Control_Cargas
        WHERE nombreArchivo = @NombreArchivo
          AND estado IN ('ETL_OK','COMPLETADO')
    )
        THROW 50003, 'Este archivo ya fue procesado anteriormente.', 1;

    IF RIGHT(@CarpetaETL,1) NOT IN ('\','/')
        SET @CarpetaETL = @CarpetaETL + '\';

    SET @RutaCompleta = @CarpetaETL + @NombreArchivo;

    SELECT @IdCarga = idCarga
    FROM dbo.Control_Cargas
    WHERE nombreArchivo = @NombreArchivo;

    IF @IdCarga IS NULL
    BEGIN
        INSERT INTO dbo.Control_Cargas
            (nombreArchivo,rutaArchivo,anioArchivo,estado,mensaje)
        VALUES
            (@NombreArchivo,@RutaCompleta,@AnioArchivo,'PENDIENTE','Iniciando proceso ETL.');

        SET @IdCarga = SCOPE_IDENTITY();
    END
    ELSE
    BEGIN
        UPDATE dbo.Control_Cargas
        SET rutaArchivo = @RutaCompleta,
            anioArchivo = @AnioArchivo,
            fechaInicio = SYSDATETIME(),
            fechaFin = NULL,
            registrosStaging = 0,
            registrosValidos = 0,
            registrosRechazados = 0,
            registrosFact = 0,
            estado = 'PENDIENTE',
            mensaje = 'Reintentando proceso ETL.'
        WHERE idCarga = @IdCarga;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        TRUNCATE TABLE dbo.StagingVentas;
        DELETE FROM dbo.VentasTransformadas WHERE idCarga = @IdCarga;

        /* Extraer las 15 columnas del CSV */
        SET @SQL = N'
            BULK INSERT dbo.StagingVentas
            FROM ''' + REPLACE(@RutaCompleta,'''','''''') + N'''
            WITH
            (
                FORMAT = ''CSV'',
                FIRSTROW = 2,
                FIELDQUOTE = ''"'',
                FIELDTERMINATOR = '';'',
                ROWTERMINATOR = ''0x0a'',
                CODEPAGE = ''65001'',
                TABLOCK
            );';

        EXEC sys.sp_executesql @SQL;

        SELECT @RegistrosStaging = COUNT(*) FROM dbo.StagingVentas;

        IF @RegistrosStaging = 0
            THROW 50004, 'El archivo CSV no contiene registros.', 1;

        /* Limpiar, convertir y validar */
        ;WITH DatosLimpios AS
        (
            SELECT
                TRY_CONVERT(INT,NULLIF(LTRIM(RTRIM(id_venta)),'')) AS id_venta,
                TRY_CONVERT(DATE,NULLIF(LTRIM(RTRIM(fecha)),''),103) AS fecha,
                NULLIF(LTRIM(RTRIM(cliente)),'') AS cliente,
                NULLIF(LTRIM(RTRIM(producto)),'') AS producto,
                NULLIF(LTRIM(RTRIM(categoria)),'') AS categoria,
                TRY_CONVERT(INT,NULLIF(LTRIM(RTRIM(cantidad)),'')) AS cantidad,
                TRY_CONVERT(DECIMAL(10,2),NULLIF(LTRIM(RTRIM(precio_unitario)),'')) AS precio_unitario,
                TRY_CONVERT(DECIMAL(10,2),NULLIF(LTRIM(RTRIM(subtotal)),'')) AS subtotal,
                CASE UPPER(NULLIF(LTRIM(RTRIM(metodo_pago)),''))
                    WHEN 'YAPE' THEN 'Yape'
                    WHEN 'PLIN' THEN 'Plin'
                    WHEN 'EFECTIVO' THEN 'Efectivo'
                    ELSE NULLIF(LTRIM(RTRIM(metodo_pago)),'')
                END AS metodo_pago,
                NULLIF(LTRIM(RTRIM(REPLACE(REPLACE(empleado,CHAR(13),''),CHAR(10),''))),'') AS empleado,
                TRY_CONVERT(INT,NULLIF(LTRIM(RTRIM(stock_actual)),'')) AS stock_actual,
                TRY_CONVERT(DATE,NULLIF(LTRIM(RTRIM(fecha_vencimiento)),''),103) AS fecha_vencimiento,
                TRY_CONVERT(DATE,NULLIF(LTRIM(RTRIM(fecha_perdida)),''),103) AS fecha_perdida,
                TRY_CONVERT(INT,NULLIF(LTRIM(RTRIM(cantidad_perdida)),'')) AS cantidad_perdida,
                CASE UPPER(NULLIF(LTRIM(RTRIM(REPLACE(REPLACE(motivo,CHAR(13),''),CHAR(10),''))),'') )
                    WHEN 'VENCIMIENTO' THEN 'Vencimiento'
                    WHEN 'DETERIORO' THEN 'Deterioro'
                    WHEN 'BAJA DEMANDA' THEN 'Baja Demanda'
                    ELSE NULL
                END AS motivo
            FROM dbo.StagingVentas
        ),
        DatosSinDuplicar AS
        (
            SELECT *, ROW_NUMBER() OVER (PARTITION BY id_venta ORDER BY id_venta) AS numeroFila
            FROM DatosLimpios
            WHERE id_venta IS NOT NULL
        )
        INSERT INTO dbo.VentasTransformadas
        (
            idCarga,anioArchivo,id_venta,fecha,cliente,producto,categoria,
            cantidad,precio_unitario,subtotal,metodo_pago,empleado,
            stock_actual,fecha_vencimiento,fecha_perdida,cantidad_perdida,motivo
        )
        SELECT
            @IdCarga,@AnioArchivo,id_venta,fecha,cliente,producto,categoria,
            cantidad,precio_unitario,subtotal,metodo_pago,empleado,
            stock_actual,fecha_vencimiento,fecha_perdida,cantidad_perdida,motivo
        FROM DatosSinDuplicar
        WHERE numeroFila = 1
          AND fecha IS NOT NULL
          AND cliente IS NOT NULL
          AND producto IS NOT NULL
          AND categoria IS NOT NULL
          AND cantidad > 0
          AND precio_unitario > 0
          AND subtotal > 0
          AND metodo_pago IS NOT NULL
          AND empleado IS NOT NULL
          AND stock_actual >= 0
          AND fecha_vencimiento IS NOT NULL
          AND
          (
              fecha_perdida IS NULL
              OR (cantidad_perdida > 0 AND motivo IS NOT NULL)
          );

        SET @RegistrosValidos = @@ROWCOUNT;
        SET @RegistrosRechazados = @RegistrosStaging - @RegistrosValidos;

        IF @RegistrosValidos = 0
            THROW 50005, 'No se encontraron registros validos.', 1;

        UPDATE dbo.Control_Cargas
        SET registrosStaging = @RegistrosStaging,
            registrosValidos = @RegistrosValidos,
            registrosRechazados = @RegistrosRechazados,
            estado = 'ETL_OK',
            mensaje = 'ETL completado: ventas, stock, vencimiento y perdidas.'
        WHERE idCarga = @IdCarga;

        COMMIT TRANSACTION;

        SELECT idCarga,nombreArchivo,anioArchivo,registrosStaging,
               registrosValidos,registrosRechazados,estado,mensaje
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

PRINT 'Procedimiento dbo.usp_ETL_CargarArchivo creado correctamente.';
GO
