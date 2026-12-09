-- ============================================================
--  19_pk_naturales_migracion.sql
--
--  MIGRACION a CLAVES PRIMARIAS NATURALES (sin Id autonumerico).
--
--  Modelo nuevo:
--    Proveedores            PK Cuit
--    LineasEnsamblaje       PK Nombre
--    ModelosEstandar        PK Nombre
--    Computadoras           PK Codigo  ("PC-000001")
--    Pagos                  PK NumeroRecibo ("REC-00000001" / "FAC-00000002")
--    Componentes_C          PK (CodigoComponente, Fecha, Hora)
--    Ventas.NumeroVenta y OrdenesProduccion.NumeroOrden: numeros de negocio
--    tomados de SECUENCIAS (ya no IDENTITY).
--
--  Las columnas hijas pasan a guardar la clave natural del padre:
--    PedidosCotizacion/OrdenesCompra.CuitProveedor, OrdenesProduccion.NombreLinea,
--    ModeloEstandarComponentes.NombreModelo, Computadoras.NombreModelo,
--    Ventas/ComputadoraComponentes.CodigoComputadora.
--
--  Es IDEMPOTENTE: solo actua si encuentra el modelo viejo (columnas Id /
--  IdProveedor / IdLinea / IdComputadora / IdModelo / IdHistorico). En una base
--  nueva no hace nada. Conserva todos los datos.
--  Como cambian las tablas protegidas, borra la linea base del digito
--  verificador (tabla DV): la aplicacion la vuelve a calcular sola.
-- ============================================================
SET NOCOUNT ON;
GO

-- Utilitaria: quita una columna junto con los indices, PK, UQ, defaults y checks que la usan.
CREATE OR ALTER PROCEDURE Mig_SoltarColumna
    @Tabla SYSNAME, @Columna SYSNAME
AS
BEGIN
    SET NOCOUNT ON;
    IF OBJECT_ID(@Tabla) IS NULL OR COL_LENGTH(@Tabla, @Columna) IS NULL RETURN;

    DECLARE @sql NVARCHAR(MAX) = N'';

    SELECT @sql += CASE WHEN x.is_primary_key = 1 OR x.is_unique_constraint = 1
                        THEN N'ALTER TABLE ' + QUOTENAME(@Tabla) + N' DROP CONSTRAINT ' + QUOTENAME(x.name) + N';'
                        ELSE N'DROP INDEX ' + QUOTENAME(x.name) + N' ON ' + QUOTENAME(@Tabla) + N';' END
    FROM (SELECT DISTINCT i.index_id, i.name, i.is_primary_key, i.is_unique_constraint
          FROM   sys.indexes i
                 JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
                 JOIN sys.columns c        ON c.object_id = ic.object_id AND c.column_id = ic.column_id
          WHERE  i.object_id = OBJECT_ID(@Tabla) AND c.name = @Columna AND i.name IS NOT NULL) x
    ORDER BY x.is_primary_key ASC;

    SELECT @sql += N'ALTER TABLE ' + QUOTENAME(@Tabla) + N' DROP CONSTRAINT ' + QUOTENAME(dc.name) + N';'
    FROM   sys.default_constraints dc
           JOIN sys.columns c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
    WHERE  dc.parent_object_id = OBJECT_ID(@Tabla) AND c.name = @Columna;

    SELECT @sql += N'ALTER TABLE ' + QUOTENAME(@Tabla) + N' DROP CONSTRAINT ' + QUOTENAME(k.name) + N';'
    FROM   sys.check_constraints k
           JOIN sys.columns c ON c.object_id = k.parent_object_id AND c.column_id = k.parent_column_id
    WHERE  k.parent_object_id = OBJECT_ID(@Tabla) AND c.name = @Columna;

    SET @sql += N'ALTER TABLE ' + QUOTENAME(@Tabla) + N' DROP COLUMN ' + QUOTENAME(@Columna) + N';';
    EXEC (@sql);
END
GO

-- ── 0) Modelo viejo detectado: se sueltan las FK y se borra la linea base del DV ──
IF COL_LENGTH('Proveedores', 'Id') IS NOT NULL OR COL_LENGTH('LineasEnsamblaje', 'Id') IS NOT NULL
   OR COL_LENGTH('ModelosEstandar', 'Id') IS NOT NULL OR COL_LENGTH('Computadoras', 'Id') IS NOT NULL
   OR COL_LENGTH('Pagos', 'Id') IS NOT NULL OR COL_LENGTH('Componentes_C', 'IdHistorico') IS NOT NULL
   OR EXISTS (SELECT 1 FROM sys.identity_columns WHERE object_id IN (OBJECT_ID('Ventas'), OBJECT_ID('OrdenesProduccion')))
BEGIN
    PRINT '>>> 19: migrando a claves primarias naturales...';

    DECLARE @drop NVARCHAR(MAX) = N'';
    SELECT @drop += N'ALTER TABLE ' + QUOTENAME(OBJECT_SCHEMA_NAME(parent_object_id)) + N'.' + QUOTENAME(OBJECT_NAME(parent_object_id))
                  + N' DROP CONSTRAINT ' + QUOTENAME(name) + N';'
    FROM   sys.foreign_keys
    WHERE  referenced_object_id IN (OBJECT_ID('Proveedores'), OBJECT_ID('LineasEnsamblaje'), OBJECT_ID('ModelosEstandar'),
                                    OBJECT_ID('Computadoras'), OBJECT_ID('Ventas'));
    IF LEN(@drop) > 0 EXEC (@drop);

    IF OBJECT_ID('DV') IS NOT NULL EXEC ('DELETE FROM DV');
END
GO

-- ── 1) Proveedores: PK = Cuit ────────────────────────────────
IF COL_LENGTH('Proveedores', 'Id') IS NOT NULL
BEGIN
    IF EXISTS (SELECT Cuit FROM Proveedores GROUP BY Cuit HAVING COUNT(*) > 1)
        THROW 52001, 'Migracion 19: hay CUIT repetidos en Proveedores. Corregilos y volve a ejecutar.', 1;

    IF COL_LENGTH('PedidosCotizacion', 'IdProveedor') IS NOT NULL
    BEGIN
        IF COL_LENGTH('PedidosCotizacion', 'CuitProveedor') IS NULL
            EXEC ('ALTER TABLE PedidosCotizacion ADD CuitProveedor NVARCHAR(20) NULL');
        EXEC ('UPDATE h SET h.CuitProveedor = p.Cuit FROM PedidosCotizacion h JOIN Proveedores p ON p.Id = h.IdProveedor');
        EXEC Mig_SoltarColumna 'PedidosCotizacion', 'IdProveedor';
        EXEC ('ALTER TABLE PedidosCotizacion ALTER COLUMN CuitProveedor NVARCHAR(20) NOT NULL');
    END

    IF OBJECT_ID('OrdenesCompra') IS NOT NULL AND COL_LENGTH('OrdenesCompra', 'IdProveedor') IS NOT NULL
    BEGIN
        IF COL_LENGTH('OrdenesCompra', 'CuitProveedor') IS NULL
            EXEC ('ALTER TABLE OrdenesCompra ADD CuitProveedor NVARCHAR(20) NULL');
        EXEC ('UPDATE h SET h.CuitProveedor = p.Cuit FROM OrdenesCompra h JOIN Proveedores p ON p.Id = h.IdProveedor');
        EXEC Mig_SoltarColumna 'OrdenesCompra', 'IdProveedor';
    END

    EXEC Mig_SoltarColumna 'Proveedores', 'Id';
    EXEC ('ALTER TABLE Proveedores ALTER COLUMN Cuit NVARCHAR(20) NOT NULL');
    IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE parent_object_id = OBJECT_ID('Proveedores') AND type = 'PK')
        EXEC ('ALTER TABLE Proveedores ADD CONSTRAINT PK_Proveedores PRIMARY KEY (Cuit)');
    PRINT '   Proveedores: PK = Cuit.';
END
GO

-- ── 2) LineasEnsamblaje: PK = Nombre ─────────────────────────
IF COL_LENGTH('LineasEnsamblaje', 'Id') IS NOT NULL
BEGIN
    IF EXISTS (SELECT Nombre FROM LineasEnsamblaje GROUP BY Nombre HAVING COUNT(*) > 1)
        THROW 52002, 'Migracion 19: hay nombres repetidos en LineasEnsamblaje. Corregilos y volve a ejecutar.', 1;

    IF COL_LENGTH('OrdenesProduccion', 'IdLinea') IS NOT NULL
    BEGIN
        IF COL_LENGTH('OrdenesProduccion', 'NombreLinea') IS NULL
            EXEC ('ALTER TABLE OrdenesProduccion ADD NombreLinea NVARCHAR(100) NULL');
        EXEC ('UPDATE o SET o.NombreLinea = l.Nombre FROM OrdenesProduccion o JOIN LineasEnsamblaje l ON l.Id = o.IdLinea');
        EXEC Mig_SoltarColumna 'OrdenesProduccion', 'IdLinea';
    END

    EXEC Mig_SoltarColumna 'LineasEnsamblaje', 'Id';
    EXEC ('ALTER TABLE LineasEnsamblaje ALTER COLUMN Nombre NVARCHAR(100) NOT NULL');
    IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE parent_object_id = OBJECT_ID('LineasEnsamblaje') AND type = 'PK')
        EXEC ('ALTER TABLE LineasEnsamblaje ADD CONSTRAINT PK_LineasEnsamblaje PRIMARY KEY (Nombre)');
    PRINT '   LineasEnsamblaje: PK = Nombre.';
END
GO

-- ── 3) ModelosEstandar: PK = Nombre ──────────────────────────
IF COL_LENGTH('ModelosEstandar', 'Id') IS NOT NULL
BEGIN
    IF EXISTS (SELECT Nombre FROM ModelosEstandar GROUP BY Nombre HAVING COUNT(*) > 1)
        THROW 52003, 'Migracion 19: hay nombres repetidos en ModelosEstandar. Corregilos y volve a ejecutar.', 1;

    IF COL_LENGTH('ModeloEstandarComponentes', 'IdModelo') IS NOT NULL
    BEGIN
        IF COL_LENGTH('ModeloEstandarComponentes', 'NombreModelo') IS NULL
            EXEC ('ALTER TABLE ModeloEstandarComponentes ADD NombreModelo NVARCHAR(150) NULL');
        EXEC ('UPDATE c SET c.NombreModelo = m.Nombre FROM ModeloEstandarComponentes c JOIN ModelosEstandar m ON m.Id = c.IdModelo');
        EXEC Mig_SoltarColumna 'ModeloEstandarComponentes', 'IdModelo';
        EXEC ('ALTER TABLE ModeloEstandarComponentes ALTER COLUMN NombreModelo NVARCHAR(150) NOT NULL');
        IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE parent_object_id = OBJECT_ID('ModeloEstandarComponentes') AND type = 'PK')
            EXEC ('ALTER TABLE ModeloEstandarComponentes ADD CONSTRAINT PK_ModeloComp PRIMARY KEY (NombreModelo, CodigoComponente)');
    END

    IF COL_LENGTH('Computadoras', 'IdModeloOrigen') IS NOT NULL
    BEGIN
        IF COL_LENGTH('Computadoras', 'NombreModelo') IS NULL
            EXEC ('ALTER TABLE Computadoras ADD NombreModelo NVARCHAR(150) NULL');
        EXEC ('UPDATE c SET c.NombreModelo = m.Nombre FROM Computadoras c JOIN ModelosEstandar m ON m.Id = c.IdModeloOrigen');
        EXEC Mig_SoltarColumna 'Computadoras', 'IdModeloOrigen';
    END

    EXEC Mig_SoltarColumna 'ModelosEstandar', 'Id';
    EXEC ('ALTER TABLE ModelosEstandar ALTER COLUMN Nombre NVARCHAR(150) NOT NULL');
    IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE parent_object_id = OBJECT_ID('ModelosEstandar') AND type = 'PK')
        EXEC ('ALTER TABLE ModelosEstandar ADD CONSTRAINT PK_ModelosEstandar PRIMARY KEY (Nombre)');
    PRINT '   ModelosEstandar: PK = Nombre.';
END
GO

-- ── 4) Computadoras: PK = Codigo ("PC-000001") ───────────────
IF COL_LENGTH('Computadoras', 'Id') IS NOT NULL
BEGIN
    DECLARE @inicio NVARCHAR(12);
    EXEC sp_executesql N'SELECT @n = CAST(ISNULL(MAX(Id), 0) + 1 AS NVARCHAR(12)) FROM Computadoras',
                       N'@n NVARCHAR(12) OUTPUT', @n = @inicio OUTPUT;
    IF NOT EXISTS (SELECT 1 FROM sys.sequences WHERE name = 'Seq_NumeroComputadora')
        EXEC ('CREATE SEQUENCE Seq_NumeroComputadora AS INT START WITH ' + @inicio + ' INCREMENT BY 1');

    IF COL_LENGTH('Computadoras', 'Codigo') IS NULL
        EXEC ('ALTER TABLE Computadoras ADD Codigo NVARCHAR(20) NULL');
    EXEC ('UPDATE Computadoras SET Codigo = N''PC-'' + RIGHT(N''000000'' + CAST(Id AS NVARCHAR(10)), 6)');

    IF COL_LENGTH('ComputadoraComponentes', 'IdComputadora') IS NOT NULL
    BEGIN
        IF COL_LENGTH('ComputadoraComponentes', 'CodigoComputadora') IS NULL
            EXEC ('ALTER TABLE ComputadoraComponentes ADD CodigoComputadora NVARCHAR(20) NULL');
        EXEC ('UPDATE h SET h.CodigoComputadora = c.Codigo FROM ComputadoraComponentes h JOIN Computadoras c ON c.Id = h.IdComputadora');
        EXEC Mig_SoltarColumna 'ComputadoraComponentes', 'IdComputadora';
        EXEC ('ALTER TABLE ComputadoraComponentes ALTER COLUMN CodigoComputadora NVARCHAR(20) NOT NULL');
        IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE parent_object_id = OBJECT_ID('ComputadoraComponentes') AND type = 'PK')
            EXEC ('ALTER TABLE ComputadoraComponentes ADD CONSTRAINT PK_CompComp PRIMARY KEY (CodigoComputadora, CodigoComponente)');
    END

    IF COL_LENGTH('Ventas', 'IdComputadora') IS NOT NULL
    BEGIN
        IF COL_LENGTH('Ventas', 'CodigoComputadora') IS NULL
            EXEC ('ALTER TABLE Ventas ADD CodigoComputadora NVARCHAR(20) NULL');
        EXEC ('UPDATE v SET v.CodigoComputadora = c.Codigo FROM Ventas v JOIN Computadoras c ON c.Id = v.IdComputadora');
        EXEC Mig_SoltarColumna 'Ventas', 'IdComputadora';
        EXEC ('ALTER TABLE Ventas ALTER COLUMN CodigoComputadora NVARCHAR(20) NOT NULL');
    END

    EXEC Mig_SoltarColumna 'Computadoras', 'Id';
    EXEC ('ALTER TABLE Computadoras ALTER COLUMN Codigo NVARCHAR(20) NOT NULL');
    IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE parent_object_id = OBJECT_ID('Computadoras') AND type = 'PK')
        EXEC ('ALTER TABLE Computadoras ADD CONSTRAINT PK_Computadoras PRIMARY KEY (Codigo)');
    PRINT '   Computadoras: PK = Codigo.';
END
GO

-- ── 5) Ventas.NumeroVenta: de IDENTITY a numero de negocio (secuencia) ──
IF EXISTS (SELECT 1 FROM sys.identity_columns WHERE object_id = OBJECT_ID('Ventas'))
BEGIN
    DECLARE @iniV NVARCHAR(12) = (SELECT CAST(ISNULL(MAX(NumeroVenta), 0) + 1 AS NVARCHAR(12)) FROM Ventas);
    IF NOT EXISTS (SELECT 1 FROM sys.sequences WHERE name = 'Seq_NumeroVenta')
        EXEC ('CREATE SEQUENCE Seq_NumeroVenta AS INT START WITH ' + @iniV + ' INCREMENT BY 1');
    EXEC sp_rename 'Ventas.NumeroVenta', 'NumeroVentaOld', 'COLUMN';
    EXEC ('ALTER TABLE Ventas ADD NumeroVenta INT NULL');
    EXEC ('UPDATE Ventas SET NumeroVenta = NumeroVentaOld');
    EXEC Mig_SoltarColumna 'Ventas', 'NumeroVentaOld';
    EXEC ('ALTER TABLE Ventas ALTER COLUMN NumeroVenta INT NOT NULL');
    EXEC ('ALTER TABLE Ventas ADD CONSTRAINT PK_Ventas PRIMARY KEY (NumeroVenta)');
    PRINT '   Ventas: NumeroVenta sin IDENTITY (Seq_NumeroVenta).';
END
GO

-- ── 6) OrdenesProduccion.NumeroOrden: de IDENTITY a numero de negocio ──
IF EXISTS (SELECT 1 FROM sys.identity_columns WHERE object_id = OBJECT_ID('OrdenesProduccion'))
BEGIN
    DECLARE @iniO NVARCHAR(12) = (SELECT CAST(ISNULL(MAX(NumeroOrden), 0) + 1 AS NVARCHAR(12)) FROM OrdenesProduccion);
    IF NOT EXISTS (SELECT 1 FROM sys.sequences WHERE name = 'Seq_NumeroOrden')
        EXEC ('CREATE SEQUENCE Seq_NumeroOrden AS INT START WITH ' + @iniO + ' INCREMENT BY 1');
    EXEC sp_rename 'OrdenesProduccion.NumeroOrden', 'NumeroOrdenOld', 'COLUMN';
    EXEC ('ALTER TABLE OrdenesProduccion ADD NumeroOrden INT NULL');
    EXEC ('UPDATE OrdenesProduccion SET NumeroOrden = NumeroOrdenOld');
    EXEC Mig_SoltarColumna 'OrdenesProduccion', 'NumeroOrdenOld';
    EXEC ('ALTER TABLE OrdenesProduccion ALTER COLUMN NumeroOrden INT NOT NULL');
    EXEC ('ALTER TABLE OrdenesProduccion ADD CONSTRAINT PK_OrdenesProduccion PRIMARY KEY (NumeroOrden)');
    PRINT '   OrdenesProduccion: NumeroOrden sin IDENTITY (Seq_NumeroOrden).';
END
GO

-- ── 7) Pagos: PK = NumeroRecibo ──────────────────────────────
IF COL_LENGTH('Pagos', 'Id') IS NOT NULL
BEGIN
    EXEC ('UPDATE Pagos SET NumeroRecibo = CASE WHEN Tipo = 0 THEN N''REC-'' ELSE N''FAC-'' END + RIGHT(N''00000000'' + CAST(Id AS NVARCHAR(10)), 8) WHERE NumeroRecibo IS NULL');
    IF EXISTS (SELECT NumeroRecibo FROM Pagos GROUP BY NumeroRecibo HAVING COUNT(*) > 1)
        THROW 52007, 'Migracion 19: hay numeros de recibo repetidos en Pagos. Corregilos y volve a ejecutar.', 1;

    DECLARE @iniR NVARCHAR(12);
    EXEC sp_executesql N'SELECT @n = CAST(ISNULL(MAX(Id), 0) + 1 AS NVARCHAR(12)) FROM Pagos',
                       N'@n NVARCHAR(12) OUTPUT', @n = @iniR OUTPUT;
    IF NOT EXISTS (SELECT 1 FROM sys.sequences WHERE name = 'Seq_NumeroRecibo')
        EXEC ('CREATE SEQUENCE Seq_NumeroRecibo AS INT START WITH ' + @iniR + ' INCREMENT BY 1');

    EXEC Mig_SoltarColumna 'Pagos', 'Id';
    EXEC ('ALTER TABLE Pagos ALTER COLUMN NumeroRecibo NVARCHAR(30) NOT NULL');
    IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE parent_object_id = OBJECT_ID('Pagos') AND type = 'PK')
        EXEC ('ALTER TABLE Pagos ADD CONSTRAINT PK_Pagos PRIMARY KEY (NumeroRecibo)');
    PRINT '   Pagos: PK = NumeroRecibo.';
END
GO

-- ── 8) Componentes_C: PK = (CodigoComponente, Fecha, Hora) ───
IF COL_LENGTH('Componentes_C', 'IdHistorico') IS NOT NULL
BEGIN
    EXEC Mig_SoltarColumna 'Componentes_C', 'IdHistorico';
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_ComponentesC_CodigoFecha' AND object_id = OBJECT_ID('Componentes_C'))
        EXEC ('DROP INDEX IX_ComponentesC_CodigoFecha ON Componentes_C');
    EXEC ('ALTER TABLE Componentes_C ALTER COLUMN Hora TIME(7) NOT NULL');
    -- Si dos versiones cayeron en el mismo segundo, la anterior se corre 1 ms.
    EXEC ('UPDATE c SET c.Hora = DATEADD(MILLISECOND, -1, c.Hora)
           FROM Componentes_C c
           WHERE c.Act = 0 AND EXISTS (SELECT 1 FROM Componentes_C d
                                       WHERE d.CodigoComponente = c.CodigoComponente AND d.Fecha = c.Fecha
                                         AND d.Hora = c.Hora AND d.Act = 1)');
    IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE parent_object_id = OBJECT_ID('Componentes_C') AND type = 'PK')
        EXEC ('ALTER TABLE Componentes_C ADD CONSTRAINT PK_Componentes_C PRIMARY KEY (CodigoComponente, Fecha, Hora)');
    PRINT '   Componentes_C: PK = (CodigoComponente, Fecha, Hora).';
END
GO

-- ── 9) Foreign keys con las claves naturales ─────────────────
IF COL_LENGTH('PedidosCotizacion', 'CuitProveedor') IS NOT NULL AND OBJECT_ID('Proveedores') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_CO_Proveedor')
    EXEC ('ALTER TABLE PedidosCotizacion ADD CONSTRAINT FK_CO_Proveedor FOREIGN KEY (CuitProveedor) REFERENCES Proveedores(Cuit)');

IF OBJECT_ID('OrdenesCompra') IS NOT NULL AND COL_LENGTH('OrdenesCompra', 'CuitProveedor') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_OC_Proveedor')
    EXEC ('ALTER TABLE OrdenesCompra ADD CONSTRAINT FK_OC_Proveedor FOREIGN KEY (CuitProveedor) REFERENCES Proveedores(Cuit)');

IF COL_LENGTH('OrdenesProduccion', 'NombreLinea') IS NOT NULL AND OBJECT_ID('LineasEnsamblaje') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_OP_Linea')
    EXEC ('ALTER TABLE OrdenesProduccion ADD CONSTRAINT FK_OP_Linea FOREIGN KEY (NombreLinea) REFERENCES LineasEnsamblaje(Nombre)');

IF OBJECT_ID('OrdenesProduccion') IS NOT NULL AND OBJECT_ID('Ventas') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_OP_Venta')
    EXEC ('ALTER TABLE OrdenesProduccion ADD CONSTRAINT FK_OP_Venta FOREIGN KEY (NumeroVenta) REFERENCES Ventas(NumeroVenta)');

IF OBJECT_ID('Pagos') IS NOT NULL AND OBJECT_ID('Ventas') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Pago_Venta')
    EXEC ('ALTER TABLE Pagos ADD CONSTRAINT FK_Pago_Venta FOREIGN KEY (NumeroVenta) REFERENCES Ventas(NumeroVenta)');

IF COL_LENGTH('ModeloEstandarComponentes', 'NombreModelo') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_ModeloComp_Modelo')
    EXEC ('ALTER TABLE ModeloEstandarComponentes ADD CONSTRAINT FK_ModeloComp_Modelo FOREIGN KEY (NombreModelo) REFERENCES ModelosEstandar(Nombre)');

IF COL_LENGTH('Computadoras', 'NombreModelo') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Computadora_ModeloOrigen')
    EXEC ('ALTER TABLE Computadoras ADD CONSTRAINT FK_Computadora_ModeloOrigen FOREIGN KEY (NombreModelo) REFERENCES ModelosEstandar(Nombre) ON DELETE SET NULL');

IF COL_LENGTH('ComputadoraComponentes', 'CodigoComputadora') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_CompComp_Comp')
    EXEC ('ALTER TABLE ComputadoraComponentes ADD CONSTRAINT FK_CompComp_Comp FOREIGN KEY (CodigoComputadora) REFERENCES Computadoras(Codigo)');

IF COL_LENGTH('Ventas', 'CodigoComputadora') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Venta_Computadora')
    EXEC ('ALTER TABLE Ventas ADD CONSTRAINT FK_Venta_Computadora FOREIGN KEY (CodigoComputadora) REFERENCES Computadoras(Codigo)');
GO

IF OBJECT_ID('Mig_SoltarColumna') IS NOT NULL DROP PROCEDURE Mig_SoltarColumna;
GO

PRINT '>>> 19: claves naturales listas. En el proximo ingreso, la aplicacion recalcula el digito verificador.';
GO
