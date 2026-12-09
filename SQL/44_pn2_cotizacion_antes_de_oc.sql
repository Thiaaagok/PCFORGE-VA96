-- ============================================================
--  44_pn2_cotizacion_antes_de_oc.sql   (PN2 / RFN2: PRIMERO COTIZAR, DESPUÉS COMPRAR)
--
--  Circuito vigente:
--    1. El sistema resalta los componentes bajo stock mínimo (Repositor).
--    2. El Repositor genera un PEDIDO DE COTIZACIÓN a un Proveedor:
--       componentes, cantidad, precio cotizado, fecha límite. Estado "Por aprobar".
--    3. El Gerente de Compras lo aprueba (Aprobado + gerente aprobador) o lo
--       desaprueba (Desaprobada: hay que generar un pedido nuevo).
--    4. Con el pedido aprobado, el Gerente registra la ORDEN DE COMPRA
--       (número, proveedor, componentes, fecha límite, repositor solicitante)
--       y la envía: nace en estado Enviada.
--    5. Recepción (factura, stock), pago y cierre: sin cambios (34 y 40).
--
--  Por eso:
--    · PedidosCotizacion.IdOrdenCompra pasa a NULL (el pedido existe antes que la OC)
--      y gana FechaLimite y DniRepositor.
--    · OrdenesCompra gana CuitProveedor.
--    · sp_OrdenesCompra_RegistrarDesdeCotizacion crea la OC y su detalle en una
--      sola transacción a partir del pedido aprobado.
--    · La numeración de OC saltea números ya usados y la secuencia se re-sincroniza
--      (una OC importada/restaurada con un número mayor hacía chocar UQ_OC_Numero).
--
--  También deshace el esquema "SolicitudesCotizacion" si alguna base llegó a
--  tenerlo (versión intermedia que nunca se publicó).
--
--  Requiere 26, 38 y 40. Idempotente: se puede correr todas las veces que haga
--  falta (el modo Reparar del instalador lo hace).
-- ============================================================

SET NOCOUNT ON;
GO

IF OBJECT_ID('tempdb..#Cambio44') IS NOT NULL DROP TABLE #Cambio44;
CREATE TABLE #Cambio44 (Que NVARCHAR(100));
GO

-- ── 0) Esquema intermedio "SolicitudesCotizacion" (no publicado) ─────────────
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_CO_Solicitud')
    ALTER TABLE PedidosCotizacion DROP CONSTRAINT FK_CO_Solicitud;
IF COL_LENGTH('PedidosCotizacion', 'IdSolicitud') IS NOT NULL
BEGIN
    ALTER TABLE PedidosCotizacion DROP COLUMN IdSolicitud;
    INSERT INTO #Cambio44 VALUES ('PedidosCotizacion.IdSolicitud eliminado');
END
IF OBJECT_ID('SolicitudCotizacionDetalle', 'U') IS NOT NULL DROP TABLE SolicitudCotizacionDetalle;
IF OBJECT_ID('SolicitudesCotizacion', 'U')      IS NOT NULL DROP TABLE SolicitudesCotizacion;
IF OBJECT_ID('sp_SolicitudesCotizacion_Agregar', 'P')         IS NOT NULL DROP PROCEDURE sp_SolicitudesCotizacion_Agregar;
IF OBJECT_ID('sp_SolicitudesCotizacion_ObtenerTodas', 'P')    IS NOT NULL DROP PROCEDURE sp_SolicitudesCotizacion_ObtenerTodas;
IF OBJECT_ID('sp_SolicitudCotizacion_ObtenerDetalle', 'P')    IS NOT NULL DROP PROCEDURE sp_SolicitudCotizacion_ObtenerDetalle;
IF OBJECT_ID('sp_SolicitudCotizacion_CambiarEstado', 'P')     IS NOT NULL DROP PROCEDURE sp_SolicitudCotizacion_CambiarEstado;
IF OBJECT_ID('sp_Cotizacion_AgregarConDetalleSolicitud', 'P') IS NOT NULL DROP PROCEDURE sp_Cotizacion_AgregarConDetalleSolicitud;
IF OBJECT_ID('sp_Cotizacion_ObtenerPorSolicitud', 'P')        IS NOT NULL DROP PROCEDURE sp_Cotizacion_ObtenerPorSolicitud;
IF OBJECT_ID('sp_Cotizacion_AsignarOrden', 'P')               IS NOT NULL DROP PROCEDURE sp_Cotizacion_AsignarOrden;
GO

-- ── 1) PedidosCotizacion.IdOrdenCompra admite NULL ──────────────────────────
IF EXISTS (SELECT 1 FROM sys.columns
           WHERE object_id = OBJECT_ID('PedidosCotizacion') AND name = 'IdOrdenCompra' AND is_nullable = 0)
BEGIN
    IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_CO_OC')
        ALTER TABLE PedidosCotizacion DROP CONSTRAINT FK_CO_OC;
    ALTER TABLE PedidosCotizacion ALTER COLUMN IdOrdenCompra NVARCHAR(30) NULL;
    INSERT INTO #Cambio44 VALUES ('PedidosCotizacion.IdOrdenCompra NULL');
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_CO_OC')
    ALTER TABLE PedidosCotizacion ADD CONSTRAINT FK_CO_OC
        FOREIGN KEY (IdOrdenCompra) REFERENCES OrdenesCompra(Id);
GO

-- ── 2) PedidosCotizacion: fecha límite y repositor solicitante ──────────────
IF COL_LENGTH('PedidosCotizacion', 'FechaLimite') IS NULL
BEGIN
    ALTER TABLE PedidosCotizacion ADD FechaLimite DATE NULL;
    INSERT INTO #Cambio44 VALUES ('PedidosCotizacion.FechaLimite');
END
IF COL_LENGTH('PedidosCotizacion', 'DniRepositor') IS NULL
BEGIN
    ALTER TABLE PedidosCotizacion ADD DniRepositor NVARCHAR(20) NULL;
    INSERT INTO #Cambio44 VALUES ('PedidosCotizacion.DniRepositor');
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_CO_Repositor')
    ALTER TABLE PedidosCotizacion ADD CONSTRAINT FK_CO_Repositor
        FOREIGN KEY (DniRepositor) REFERENCES Usuarios(Dni);
GO

-- Pedidos del circuito anterior: heredan plazo y repositor de su orden.
IF EXISTS (SELECT 1 FROM #Cambio44 WHERE Que IN ('PedidosCotizacion.FechaLimite', 'PedidosCotizacion.DniRepositor'))
    UPDATE c
    SET    c.FechaLimite  = ISNULL(c.FechaLimite, oc.FechaLimite),
           c.DniRepositor = ISNULL(c.DniRepositor, oc.DniRepositor)
    FROM   PedidosCotizacion c
           INNER JOIN OrdenesCompra oc ON oc.Id = c.IdOrdenCompra;
GO

-- ── 3) OrdenesCompra.CuitProveedor ─────────────────────────────────────────────
IF COL_LENGTH('OrdenesCompra', 'CuitProveedor') IS NULL
BEGIN
    ALTER TABLE OrdenesCompra ADD CuitProveedor NVARCHAR(20) NULL;
    INSERT INTO #Cambio44 VALUES ('OrdenesCompra.CuitProveedor');
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_OC_Proveedor')
    ALTER TABLE OrdenesCompra ADD CONSTRAINT FK_OC_Proveedor
        FOREIGN KEY (CuitProveedor) REFERENCES Proveedores(Cuit);
GO

-- Órdenes anteriores: el proveedor es el de su cotización aprobada.
IF EXISTS (SELECT 1 FROM #Cambio44 WHERE Que = 'OrdenesCompra.CuitProveedor')
    UPDATE oc
    SET    oc.CuitProveedor = c.CuitProveedor
    FROM   OrdenesCompra oc
           CROSS APPLY (SELECT TOP 1 x.CuitProveedor
                        FROM   PedidosCotizacion x
                        WHERE  x.IdOrdenCompra = oc.Id AND x.Estado = 1 /*Aprobado*/
                        ORDER  BY x.FechaEmision DESC) c
    WHERE  oc.CuitProveedor IS NULL;
GO

-- ── 4) Numeración de OC ──────────────────────────────────────────────────────
-- La secuencia tiene que ir por delante del mayor número ya usado.
DECLARE @MaxNumero INT = (SELECT MAX(NumeroCompra) FROM OrdenesCompra);
DECLARE @Actual    BIGINT = (SELECT CONVERT(BIGINT, current_value) FROM sys.sequences WHERE name = 'Seq_NumeroCompra');
IF @MaxNumero IS NOT NULL AND @Actual IS NOT NULL AND @Actual <= @MaxNumero
BEGIN
    DECLARE @sql NVARCHAR(200) = N'ALTER SEQUENCE Seq_NumeroCompra RESTART WITH ' + CAST(@MaxNumero + 1 AS NVARCHAR(20));
    EXEC (@sql);
    PRINT '    Seq_NumeroCompra re-sincronizada: próxima OC #' + CAST(@MaxNumero + 1 AS NVARCHAR(20));
END
GO

-- ============================================================
--  SPs
-- ============================================================

-- Alta del pedido de cotización (cabecera + líneas en una transacción).
-- @Detalle: <detalle><d c="CPU-001" q="8" p="120.50"/>...</detalle>
CREATE OR ALTER PROCEDURE sp_Cotizacion_Registrar
    @Numero       NVARCHAR(30),
    @CuitProveedor  NVARCHAR(20),
    @FechaLimite  DATE,
    @DniRepositor NVARCHAR(20),
    @Condiciones  NVARCHAR(500),
    @Detalle      XML
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Lineas TABLE (Codigo NVARCHAR(50) PRIMARY KEY, Cantidad INT, Precio DECIMAL(18,2));
    INSERT INTO @Lineas (Codigo, Cantidad, Precio)
    SELECT x.value('@c', 'NVARCHAR(50)'),
           x.value('@q', 'INT'),
           x.value('@p', 'DECIMAL(18,2)')
    FROM   @Detalle.nodes('/detalle/d') AS t(x);

    IF NOT EXISTS (SELECT 1 FROM @Lineas)
        THROW 50001, 'El pedido de cotización no tiene componentes.', 1;

    BEGIN TRANSACTION;

    INSERT INTO PedidosCotizacion (Numero, IdOrdenCompra, CuitProveedor, Estado, Costo, Condiciones,
                                   FechaLimite, DniRepositor)
    SELECT @Numero, NULL, @CuitProveedor, 0 /*PorAprobar*/, SUM(ROUND(Cantidad * Precio, 2)), @Condiciones,
           @FechaLimite, @DniRepositor
    FROM   @Lineas;

    INSERT INTO PedidoCotizacionDetalle (NumeroCotizacion, CodigoComponente, Cantidad, PrecioUnitario)
    SELECT @Numero, Codigo, Cantidad, Precio FROM @Lineas;

    COMMIT TRANSACTION;
END
GO

-- Próximo número de OC libre (la secuencia puede haber quedado detrás de un
-- número cargado a mano o restaurado).
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_SiguienteNumero @NumeroCompra INT OUTPUT AS
BEGIN
    SET NOCOUNT ON;
    SET @NumeroCompra = NEXT VALUE FOR Seq_NumeroCompra;
    WHILE EXISTS (SELECT 1 FROM OrdenesCompra WHERE NumeroCompra = @NumeroCompra)
        SET @NumeroCompra = NEXT VALUE FOR Seq_NumeroCompra;
END
GO

-- Circuito anterior (orden sin cotización previa). Se mantiene por compatibilidad.
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_Agregar
    @Id NVARCHAR(30), @FechaLimite DATE, @DniRepositor NVARCHAR(20), @NumeroCompra INT OUTPUT AS
BEGIN
    SET NOCOUNT ON;
    EXEC sp_OrdenesCompra_SiguienteNumero @NumeroCompra OUTPUT;
    INSERT INTO OrdenesCompra (Id, NumeroCompra, FechaLimite, DniRepositor, Estado)
    VALUES (@Id, @NumeroCompra, @FechaLimite, @DniRepositor, 0);
END
GO

-- La orden se genera desde el pedido aprobado: proveedor, repositor y detalle
-- salen del pedido; nace Enviada. Todo o nada.
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_RegistrarDesdeCotizacion
    @Id               NVARCHAR(30),
    @NumeroCotizacion NVARCHAR(30),
    @FechaLimite      DATE,
    @NumeroCompra     INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    DECLARE @Estado INT, @IdOc NVARCHAR(30), @CuitProveedor NVARCHAR(20), @DniRepositor NVARCHAR(20);
    SELECT @Estado = Estado, @IdOc = IdOrdenCompra, @CuitProveedor = CuitProveedor, @DniRepositor = DniRepositor
    FROM   PedidosCotizacion WITH (UPDLOCK, HOLDLOCK)
    WHERE  Numero = @NumeroCotizacion;

    IF @Estado IS NULL
        THROW 50010, 'No existe el pedido de cotización.', 1;
    IF @Estado <> 1 /*Aprobado*/
        THROW 50011, 'Sólo un pedido de cotización aprobado genera una orden de compra.', 1;
    IF @IdOc IS NOT NULL
        THROW 50012, 'El pedido de cotización ya tiene su orden de compra.', 1;
    IF NOT EXISTS (SELECT 1 FROM PedidoCotizacionDetalle WHERE NumeroCotizacion = @NumeroCotizacion)
        THROW 50013, 'El pedido de cotización no tiene componentes.', 1;

    EXEC sp_OrdenesCompra_SiguienteNumero @NumeroCompra OUTPUT;

    INSERT INTO OrdenesCompra (Id, NumeroCompra, FechaLimite, DniRepositor, Estado, CuitProveedor)
    VALUES (@Id, @NumeroCompra, @FechaLimite, @DniRepositor, 1 /*Enviada*/, @CuitProveedor);

    INSERT INTO OrdenCompraDetalle (IdOrdenCompra, CodigoComponente, Cantidad)
    SELECT @Id, CodigoComponente, Cantidad
    FROM   PedidoCotizacionDetalle
    WHERE  NumeroCotizacion = @NumeroCotizacion;

    UPDATE PedidosCotizacion SET IdOrdenCompra = @Id WHERE Numero = @NumeroCotizacion;

    COMMIT TRANSACTION;
END
GO

CREATE OR ALTER PROCEDURE sp_OrdenesCompra_ObtenerTodas AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, NumeroCompra, FechaLimite, DniRepositor, Estado, FechaCierre, MotivoCierre, CuitProveedor
    FROM   OrdenesCompra
    ORDER  BY NumeroCompra DESC;
END
GO

CREATE OR ALTER PROCEDURE sp_Cotizacion_ObtenerTodas AS
BEGIN
    SET NOCOUNT ON;
    SELECT Numero, IdOrdenCompra, CuitProveedor, Estado, Costo, Condiciones, FechaEmision,
           DniGerenteAprobador, FechaLimite, DniRepositor
    FROM   PedidosCotizacion
    ORDER  BY FechaEmision DESC;
END
GO

CREATE OR ALTER PROCEDURE sp_Cotizacion_ObtenerPorOrden @IdOrdenCompra NVARCHAR(30) AS
BEGIN
    SET NOCOUNT ON;
    SELECT Numero, IdOrdenCompra, CuitProveedor, Estado, Costo, Condiciones, FechaEmision,
           DniGerenteAprobador, FechaLimite, DniRepositor
    FROM   PedidosCotizacion
    WHERE  IdOrdenCompra = @IdOrdenCompra
    ORDER  BY FechaEmision DESC;
END
GO

-- ── 5) Patentes: la descripción acompaña al circuito nuevo ───────────────────
-- Los Id NO cambian: son los nombres de PatenteEnum06AV.
UPDATE Patentes SET Descripcion = 'Registrar pedidos de cotización y recepciones (Repositor)'
WHERE  Id = 'RegistrarOrdenCompra' AND Descripcion <> 'Registrar pedidos de cotización y recepciones (Repositor)';
IF @@ROWCOUNT > 0 INSERT INTO #Cambio44 VALUES ('Patentes.RegistrarOrdenCompra');

UPDATE Patentes SET Descripcion = 'Aprobar cotizaciones y emitir la orden de compra (Gerente de Compras)'
WHERE  Id = 'AprobarCotizacion' AND Descripcion <> 'Aprobar cotizaciones y emitir la orden de compra (Gerente de Compras)';
IF @@ROWCOUNT > 0 INSERT INTO #Cambio44 VALUES ('Patentes.AprobarCotizacion');
GO

-- ── 6) Dígito verificador ────────────────────────────────────────────────────
-- Sólo si este script cambió estructura o datos de tablas protegidas: el
-- sistema recalcula la línea base en el próximo ingreso.
IF EXISTS (SELECT 1 FROM #Cambio44) AND OBJECT_ID('DV', 'U') IS NOT NULL
    DELETE FROM DV;
GO

DROP TABLE #Cambio44;
GO

PRINT '>>> 44: pedido de cotización antes de la orden de compra listo.';
GO
