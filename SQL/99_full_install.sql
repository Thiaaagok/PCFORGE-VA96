-- ============================================================
--  99_full_install.sql - generado por el instalador (PCFORGE.exe --consola --exportar-script).
--  No editar a mano: es la concatenación, en orden, de los mismos
--  SQL\NN_*.sql que ejecuta el instalador (los 99_* se excluyen).
--  Idempotente: crea la base si falta y se puede volver a ejecutar
--  para reparar sin perder datos. Se ejecuta tal cual en SSMS (F5).
--  Scripts incluidos: 40
--    00_schema.sql
--    01_sp_ObtenerPatentesUsuario.sql
--    02_seed_patentes_familias_rol.sql
--    03_seed_roles_gerente_usuariogeneral.sql
--    04_seed_patentes_gestion_roles_familias.sql
--    05_sp_patentes_crud.sql
--    06_seed_patente_gestion_patentes.sql
--    07_sp_roles.sql
--    07_tabla_dv.sql
--    08_patente_reparacion_dv.sql
--    08_sp_familias.sql
--    09_fix_patentes_duplicadas_rol.sql
--    09_sp_patentes_lectura.sql
--    10_seed_admin.sql
--    11_seed_patente_reparar_integridad.sql
--    19_pk_naturales_migracion.sql
--    20_pcfactory_clientes.sql
--    21_pcfactory_componentes.sql
--    23_pcfactory_proveedores.sql
--    24_pcfactory_lineas.sql
--    25_pcfactory_produccion.sql
--    26_pcfactory_compras.sql
--    27_pcfactory_patentes.sql
--    28_pcfactory_modelos.sql
--    29_pcfactory_bitacora_componentes.sql
--    30_seed_demo_pcfactory.sql
--    31_pcfactory_patentes_compras.sql
--    32_sincronizar_patentes.sql
--    33_liberar_lineas_trabadas.sql
--    34_recepcion_parcial.sql
--    35_computadora_modelo_origen.sql
--    36_reporte_ventas_produccion.sql
--    37_serializacion.sql
--    38_cotizacion_precio_por_item.sql
--    39_compatibilidad_componentes.sql
--    40_compras_pn2.sql
--    41_notificaciones.sql
--    42_reporte_combos_stock_parado.sql
--    43_limpiar_patentes_repetidas.sql
--    44_pn2_cotizacion_antes_de_oc.sql
-- ============================================================
SET NOCOUNT ON;
GO
IF DB_ID(N'IngSoftValdezAlegre') IS NULL CREATE DATABASE [IngSoftValdezAlegre];
GO
USE [IngSoftValdezAlegre];
GO

-- ############################################################
-- ##  00_schema.sql
-- ############################################################
-- ============================================================
--  00_schema.sql  —  Estructura base de la base de datos
--  IngSoftValdezAlegre (Gestión de Usuarios / Seguridad).
--
--  Este script crea TODAS las tablas del modelo de seguridad
--  (usuarios, roles, familias, patentes y sus relaciones) más
--  las tablas de auditoría (Bitacora, IntentosLogin) y la de
--  integridad (DV). Es idempotente: se puede correr varias veces
--  sin romper nada, porque cada objeto se crea solo si no existe.
--
--  Lo ejecuta el Instalador ANTES que los seeds y procedimientos.
-- ============================================================

SET NOCOUNT ON;
GO

-- ── ROLES ────────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Roles')
CREATE TABLE Roles (
    Id          NVARCHAR(450) NOT NULL PRIMARY KEY,
    Descripcion NVARCHAR(255) NOT NULL,
    Codigo      NVARCHAR(50)  NULL
);
GO

-- ── FAMILIAS ─────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Familias')
CREATE TABLE Familias (
    Id          NVARCHAR(450) NOT NULL PRIMARY KEY,
    Descripcion NVARCHAR(255) NOT NULL
);
GO

-- ── PATENTES ─────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Patentes')
CREATE TABLE Patentes (
    Id          NVARCHAR(100) NOT NULL PRIMARY KEY,
    Descripcion NVARCHAR(255) NOT NULL
);
GO

-- ── USUARIOS ─────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Usuarios')
CREATE TABLE Usuarios (
    Dni                    NVARCHAR(20)  NOT NULL PRIMARY KEY,
    Nombre                 NVARCHAR(100) NOT NULL,
    Apellido               NVARCHAR(100) NOT NULL,
    Email                  NVARCHAR(255) NULL,
    IdRol                  NVARCHAR(450) NULL,
    Activo                 BIT           NOT NULL CONSTRAINT DF_Usuarios_Activo   DEFAULT (1),
    Bloqueado              BIT           NOT NULL CONSTRAINT DF_Usuarios_Bloqueado DEFAULT (0),
    Login                  NVARCHAR(100) NOT NULL,
    Contrasenia            NVARCHAR(255) NOT NULL,
    DebeCambiarContrasenia BIT           NOT NULL CONSTRAINT DF_Usuarios_DebeCambiar DEFAULT (0),
    Idioma                 NVARCHAR(10)  NULL,
    CONSTRAINT FK_Usuarios_Roles FOREIGN KEY (IdRol) REFERENCES Roles(Id)
);
GO

-- ── RELACIÓN ROL → PATENTES ──────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'RolPatentes')
CREATE TABLE RolPatentes (
    IdRol     NVARCHAR(450) NOT NULL,
    IdPatente NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_RolPatentes PRIMARY KEY (IdRol, IdPatente),
    CONSTRAINT FK_RolPatentes_Roles    FOREIGN KEY (IdRol)     REFERENCES Roles(Id),
    CONSTRAINT FK_RolPatentes_Patentes FOREIGN KEY (IdPatente) REFERENCES Patentes(Id)
);
GO

-- ── RELACIÓN ROL → FAMILIAS ──────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'RolFamilias')
CREATE TABLE RolFamilias (
    IdRol     NVARCHAR(450) NOT NULL,
    IdFamilia NVARCHAR(450) NOT NULL,
    CONSTRAINT PK_RolFamilias PRIMARY KEY (IdRol, IdFamilia),
    CONSTRAINT FK_RolFamilias_Roles    FOREIGN KEY (IdRol)     REFERENCES Roles(Id),
    CONSTRAINT FK_RolFamilias_Familias FOREIGN KEY (IdFamilia) REFERENCES Familias(Id)
);
GO

-- ── RELACIÓN FAMILIA → PATENTES ──────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'FamiliaPatentes')
CREATE TABLE FamiliaPatentes (
    IdFamilia NVARCHAR(450) NOT NULL,
    IdPatente NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_FamiliaPatentes PRIMARY KEY (IdFamilia, IdPatente),
    CONSTRAINT FK_FamiliaPatentes_Familias FOREIGN KEY (IdFamilia) REFERENCES Familias(Id),
    CONSTRAINT FK_FamiliaPatentes_Patentes FOREIGN KEY (IdPatente) REFERENCES Patentes(Id)
);
GO

-- ── JERARQUÍA FAMILIA → FAMILIA ──────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'FamiliaFamilias')
CREATE TABLE FamiliaFamilias (
    IdPadre NVARCHAR(450) NOT NULL,
    IdHijo  NVARCHAR(450) NOT NULL,
    CONSTRAINT PK_FamiliaFamilias PRIMARY KEY (IdPadre, IdHijo),
    CONSTRAINT FK_FamiliaFamilias_Padre FOREIGN KEY (IdPadre) REFERENCES Familias(Id),
    CONSTRAINT FK_FamiliaFamilias_Hijo  FOREIGN KEY (IdHijo)  REFERENCES Familias(Id)
);
GO

-- ── AUDITORÍA: BITÁCORA ──────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Bitacora')
CREATE TABLE Bitacora (
    Id          NVARCHAR(50)  NOT NULL PRIMARY KEY,
    Codigo      NVARCHAR(50)  NULL,
    Categoria   NVARCHAR(50)  NULL,
    Criticidad  NVARCHAR(50)  NULL,
    Descripcion NVARCHAR(MAX) NULL,
    Fecha       DATETIME      NOT NULL CONSTRAINT DF_Bitacora_Fecha DEFAULT (GETDATE()),
    Modulo      NVARCHAR(50)  NULL,
    UsuarioDni  NVARCHAR(20)  NULL
);
GO

-- ── AUDITORÍA: INTENTOS DE LOGIN ─────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'IntentosLogin')
CREATE TABLE IntentosLogin (
    Id         NVARCHAR(50) NOT NULL PRIMARY KEY,
    UsuarioDni NVARCHAR(20) NOT NULL,
    Fecha      DATETIME     NOT NULL CONSTRAINT DF_IntentosLogin_Fecha DEFAULT (GETDATE()),
    Exitoso    BIT          NOT NULL
);
GO

-- ── INTEGRIDAD: DÍGITO VERIFICADOR ───────────────────────────
-- (La app también la crea en tiempo de ejecución; se incluye acá
--  para dejar la BD completa desde la instalación.)
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'DV')
CREATE TABLE DV (
    Tabla NVARCHAR(128) NOT NULL PRIMARY KEY,
    DVH   NVARCHAR(64)  NOT NULL,
    DVV   NVARCHAR(64)  NOT NULL
);
GO

PRINT 'Esquema base creado/verificado correctamente.';
GO

-- ############################################################
-- ##  01_sp_ObtenerPatentesUsuario.sql
-- ############################################################
-- ============================================================
--  sp_ObtenerPatentesUsuario
--  Devuelve todas las patentes del rol indicado expandiendo
--  la jerarquía de familias en forma recursiva (N niveles).
--
--  Flujo:
--    1. CTE "FamiliasDelRol"   → familias directas del rol (RolFamilias)
--    2. CTE "FamiliasExpandidas" → expande cada familia hacia sus hijos
--                                  recursivamente (FamiliaFamilias)
--    3. Patentes de esas familias (FamiliaPatentes)
--       UNION
--       Patentes directas del rol (RolPatentes)
-- ============================================================

IF OBJECT_ID('dbo.sp_ObtenerPatentesUsuario', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_ObtenerPatentesUsuario;
GO

CREATE PROCEDURE dbo.sp_ObtenerPatentesUsuario
    @IdRol NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;

    WITH FamiliasDelRol AS (
        -- Familias asignadas directamente al rol
        SELECT rf.IdFamilia AS Id
        FROM   RolFamilias rf
        WHERE  rf.IdRol = @IdRol
    ),
    FamiliasExpandidas AS (
        -- Punto de anclaje: familias directas del rol
        SELECT Id FROM FamiliasDelRol

        UNION ALL

        -- Paso recursivo: hijos de cada familia ya acumulada
        SELECT ff.IdHijo
        FROM   FamiliaFamilias    ff
        INNER JOIN FamiliasExpandidas fe ON fe.Id = ff.IdPadre
    )

    -- Patentes que vienen de las familias (todos los niveles)
    SELECT DISTINCT p.Id, p.Descripcion
    FROM   Patentes         p
    INNER JOIN FamiliaPatentes fp ON fp.IdPatente = p.Id
    INNER JOIN FamiliasExpandidas fe ON fe.Id      = fp.IdFamilia

    UNION

    -- Patentes asignadas directamente al rol (RolPatentes)
    SELECT p.Id, p.Descripcion
    FROM   Patentes   p
    INNER JOIN RolPatentes rp ON rp.IdPatente = p.Id
    WHERE  rp.IdRol = @IdRol;
END;
GO

-- ############################################################
-- ##  02_seed_patentes_familias_rol.sql
-- ############################################################
-- ============================================================
--  Seed: Patentes, Familias, Jerarquías y Rol Administrador
--
--  Estructura elegida:
--
--    Rol "Administrador"
--     └── Familia "Administracion"          (vía RolFamilias)
--           ├── Familia "GestionUsuarios"   (vía FamiliaFamilias)
--           │     ├── VerUsuarios
--           │     ├── CrearUsuarios
--           │     ├── EditarUsuarios
--           │     ├── ActDesactivarUsuarios
--           │     └── DesbloquearUsuarios
--           └── Familia "GestionBitacora"   (vía FamiliaFamilias)
--                 ├── VerBitacora
--                 └── ExportarBitacora
--
--  Ventaja: futuras roles pueden reutilizar las familias hoja
--  sin necesidad de duplicar patentes.
-- ============================================================

BEGIN TRANSACTION;
BEGIN TRY

    -- ── PATENTES ─────────────────────────────────────────────
    -- Los Ids deben coincidir EXACTAMENTE con los valores del enum PatenteEnum.

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'VerUsuarios')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('VerUsuarios',          'Ver usuarios');

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'CrearUsuarios')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('CrearUsuarios',        'Crear usuarios');

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'EditarUsuarios')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('EditarUsuarios',       'Editar usuarios');

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'ActDesactivarUsuarios')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('ActDesactivarUsuarios','Activar / Desactivar usuarios');

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'DesbloquearUsuarios')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('DesbloquearUsuarios',  'Desbloquear usuarios');

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'VerBitacora')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('VerBitacora',          'Ver bitácora');

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'ExportarBitacora')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('ExportarBitacora',     'Exportar bitácora');

    -- ── FAMILIAS ─────────────────────────────────────────────

    IF NOT EXISTS (SELECT 1 FROM Familias WHERE Id = 'GestionUsuarios')
        INSERT INTO Familias (Id, Descripcion) VALUES ('GestionUsuarios',  'Gestión de usuarios');

    IF NOT EXISTS (SELECT 1 FROM Familias WHERE Id = 'GestionBitacora')
        INSERT INTO Familias (Id, Descripcion) VALUES ('GestionBitacora',  'Gestión de bitácora');

    IF NOT EXISTS (SELECT 1 FROM Familias WHERE Id = 'Administracion')
        INSERT INTO Familias (Id, Descripcion) VALUES ('Administracion',   'Administración del sistema');

    -- ── JERARQUÍA DE FAMILIAS ─────────────────────────────────
    -- "Administracion" es padre de las dos familias hoja.

    IF NOT EXISTS (SELECT 1 FROM FamiliaFamilias WHERE IdPadre = 'Administracion' AND IdHijo = 'GestionUsuarios')
        INSERT INTO FamiliaFamilias (IdPadre, IdHijo) VALUES ('Administracion', 'GestionUsuarios');

    IF NOT EXISTS (SELECT 1 FROM FamiliaFamilias WHERE IdPadre = 'Administracion' AND IdHijo = 'GestionBitacora')
        INSERT INTO FamiliaFamilias (IdPadre, IdHijo) VALUES ('Administracion', 'GestionBitacora');

    -- ── JERARQUÍA DE PATENTES ─────────────────────────────────
    -- Familia "GestionUsuarios"

    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes WHERE IdFamilia = 'GestionUsuarios' AND IdPatente = 'VerUsuarios')
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente) VALUES ('GestionUsuarios', 'VerUsuarios');

    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes WHERE IdFamilia = 'GestionUsuarios' AND IdPatente = 'CrearUsuarios')
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente) VALUES ('GestionUsuarios', 'CrearUsuarios');

    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes WHERE IdFamilia = 'GestionUsuarios' AND IdPatente = 'EditarUsuarios')
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente) VALUES ('GestionUsuarios', 'EditarUsuarios');

    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes WHERE IdFamilia = 'GestionUsuarios' AND IdPatente = 'ActDesactivarUsuarios')
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente) VALUES ('GestionUsuarios', 'ActDesactivarUsuarios');

    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes WHERE IdFamilia = 'GestionUsuarios' AND IdPatente = 'DesbloquearUsuarios')
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente) VALUES ('GestionUsuarios', 'DesbloquearUsuarios');

    -- Familia "GestionBitacora"

    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes WHERE IdFamilia = 'GestionBitacora' AND IdPatente = 'VerBitacora')
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente) VALUES ('GestionBitacora', 'VerBitacora');

    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes WHERE IdFamilia = 'GestionBitacora' AND IdPatente = 'ExportarBitacora')
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente) VALUES ('GestionBitacora', 'ExportarBitacora');

    -- ── ROL ADMINISTRADOR ─────────────────────────────────────
    -- El rol ya existe en la BD, pero lo creamos si no está.

    IF NOT EXISTS (SELECT 1 FROM Roles WHERE Id = 'Administrador')
        INSERT INTO Roles (Id, Descripcion, Codigo) VALUES ('Administrador', 'Administrador', 'ADM');

    -- ── ROL → FAMILIA ─────────────────────────────────────────
    -- El rol Administrador recibe la familia raíz; el SP hace el resto.

    IF NOT EXISTS (SELECT 1 FROM RolFamilias WHERE IdRol = 'Administrador' AND IdFamilia = 'Administracion')
        INSERT INTO RolFamilias (IdRol, IdFamilia) VALUES ('Administrador', 'Administracion');

    COMMIT TRANSACTION;
    PRINT 'Seed completado correctamente.';

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    PRINT 'Error en el seed: ' + ERROR_MESSAGE();
    THROW;
END CATCH;
GO

-- ############################################################
-- ##  03_seed_roles_gerente_usuariogeneral.sql
-- ############################################################
-- ============================================================
--  Seed: Roles "Gerente" y "Usuario General"
--
--  Estructura de permisos:
--
--  Rol "UsuarioGeneral"
--   └── Familia "VisualizacionUsuarios"
--         └── VerUsuarios
--
--  Rol "Gerente"
--   ├── Familia "VisualizacionUsuarios"  (reutilizada)
--   │     └── VerUsuarios
--   ├── Familia "EdicionUsuarios"
--   │     └── EditarUsuarios
--   └── Familia "GestionBitacora"        (reutilizada del Administrador)
--         ├── VerBitacora
--         └── ExportarBitacora
--
--  Nota: Administrador mantiene GestionUsuarios completa (CRUD + bloqueos).
--        Gerente solo puede ver, editar y gestionar la bitácora.
--        UsuarioGeneral solo puede ver la lista de usuarios.
-- ============================================================

BEGIN TRANSACTION;
BEGIN TRY

    -- ── FAMILIAS NUEVAS ───────────────────────────────────────

    IF NOT EXISTS (SELECT 1 FROM Familias WHERE Id = 'VisualizacionUsuarios')
        INSERT INTO Familias (Id, Descripcion)
        VALUES ('VisualizacionUsuarios', 'Visualización de usuarios');

    IF NOT EXISTS (SELECT 1 FROM Familias WHERE Id = 'EdicionUsuarios')
        INSERT INTO Familias (Id, Descripcion)
        VALUES ('EdicionUsuarios', 'Edición de usuarios');

    -- ── PATENTES EN FAMILIAS NUEVAS ───────────────────────────

    -- VisualizacionUsuarios → VerUsuarios
    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes
                   WHERE IdFamilia = 'VisualizacionUsuarios' AND IdPatente = 'VerUsuarios')
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente)
        VALUES ('VisualizacionUsuarios', 'VerUsuarios');

    -- EdicionUsuarios → EditarUsuarios
    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes
                   WHERE IdFamilia = 'EdicionUsuarios' AND IdPatente = 'EditarUsuarios')
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente)
        VALUES ('EdicionUsuarios', 'EditarUsuarios');

    -- ── ROLES NUEVOS ──────────────────────────────────────────

    IF NOT EXISTS (SELECT 1 FROM Roles WHERE Id = 'UsuarioGeneral')
        INSERT INTO Roles (Id, Descripcion, Codigo)
        VALUES ('UsuarioGeneral', 'Usuario General', 'USR');

    IF NOT EXISTS (SELECT 1 FROM Roles WHERE Id = 'Gerente')
        INSERT INTO Roles (Id, Descripcion, Codigo)
        VALUES ('Gerente', 'Gerente', 'GER');

    -- ── ROL → FAMILIAS ────────────────────────────────────────

    -- Usuario General: solo ver usuarios
    IF NOT EXISTS (SELECT 1 FROM RolFamilias
                   WHERE IdRol = 'UsuarioGeneral' AND IdFamilia = 'VisualizacionUsuarios')
        INSERT INTO RolFamilias (IdRol, IdFamilia)
        VALUES ('UsuarioGeneral', 'VisualizacionUsuarios');

    -- Gerente: ver + editar usuarios, ver + exportar bitácora
    IF NOT EXISTS (SELECT 1 FROM RolFamilias
                   WHERE IdRol = 'Gerente' AND IdFamilia = 'VisualizacionUsuarios')
        INSERT INTO RolFamilias (IdRol, IdFamilia)
        VALUES ('Gerente', 'VisualizacionUsuarios');

    IF NOT EXISTS (SELECT 1 FROM RolFamilias
                   WHERE IdRol = 'Gerente' AND IdFamilia = 'EdicionUsuarios')
        INSERT INTO RolFamilias (IdRol, IdFamilia)
        VALUES ('Gerente', 'EdicionUsuarios');

    IF NOT EXISTS (SELECT 1 FROM RolFamilias
                   WHERE IdRol = 'Gerente' AND IdFamilia = 'GestionBitacora')
        INSERT INTO RolFamilias (IdRol, IdFamilia)
        VALUES ('Gerente', 'GestionBitacora');

    COMMIT TRANSACTION;
    PRINT 'Roles Gerente y UsuarioGeneral creados correctamente.';

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    PRINT 'Error: ' + ERROR_MESSAGE();
    THROW;
END CATCH;
GO

-- ############################################################
-- ##  04_seed_patentes_gestion_roles_familias.sql
-- ############################################################
-- ============================================================
--  Seed: Patentes de acceso a las pantallas de Roles y Familias
--
--  Estructura elegida:
--
--    Rol "Administrador"
--     ├── GestionarRoles      (vía RolPatentes, patente directa)
--     └── GestionarFamilias   (vía RolPatentes, patente directa)
--
--  Estas dos patentes NO habilitan ninguna acción de negocio por sí
--  mismas: solo se usan para decidir si el botón/pantalla de Roles y
--  el de Familias se muestran en FRMMain (ver EsAdministrador/TienePermiso
--  en FRMMain.cs). Quien no las tenga, no puede ni ver esas pantallas.
-- ============================================================

BEGIN TRANSACTION;
BEGIN TRY

    -- ── PATENTES ─────────────────────────────────────────────
    -- Los Ids deben coincidir EXACTAMENTE con los valores del enum PatenteEnum06AV.

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'GestionarRoles')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('GestionarRoles',    'Gestionar roles');

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'GestionarFamilias')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('GestionarFamilias', 'Gestionar familias');

    -- ── ROL ADMINISTRADOR → PATENTES DIRECTAS ────────────────
    -- Se asignan directo al rol (RolPatentes), no a través de una familia,
    -- porque son patentes de acceso a pantalla y no de negocio.
    --
    -- El Id del rol Administrador NO es necesariamente el literal
    -- 'Administrador' (en esta base, por ejemplo, es un código numérico
    -- distinto, con Descripcion = 'Administrador' y Codigo = 'ADM').
    -- Por eso se busca el Id real en vez de asumirlo.

    DECLARE @IdRolAdmin NVARCHAR(450);

    SELECT @IdRolAdmin = Id
    FROM Roles
    WHERE Descripcion = 'Administrador' OR Codigo = 'ADM';

    IF @IdRolAdmin IS NULL
    BEGIN
        RAISERROR('No se encontró el rol Administrador (buscado por Descripcion o Codigo=ADM).', 16, 1);
    END

    IF NOT EXISTS (SELECT 1 FROM RolPatentes WHERE IdRol = @IdRolAdmin AND IdPatente = 'GestionarRoles')
        INSERT INTO RolPatentes (IdRol, IdPatente) VALUES (@IdRolAdmin, 'GestionarRoles');

    IF NOT EXISTS (SELECT 1 FROM RolPatentes WHERE IdRol = @IdRolAdmin AND IdPatente = 'GestionarFamilias')
        INSERT INTO RolPatentes (IdRol, IdPatente) VALUES (@IdRolAdmin, 'GestionarFamilias');

    COMMIT TRANSACTION;
    PRINT 'Seed de GestionarRoles / GestionarFamilias completado correctamente.';

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    PRINT 'Error en el seed: ' + ERROR_MESSAGE();
    THROW;
END CATCH;
GO

-- ############################################################
-- ##  05_sp_patentes_crud.sql
-- ############################################################
-- ============================================================
--  ABM de Patentes: altas, modificaciones y bajas.
--
--  Hasta ahora Patentes solo se consumía en modo lectura
--  (sp_Patentes_ObtenerTodos / sp_Patentes_ObtenerPorId). Esta
--  pantalla nueva permite gestionarlas directamente, así que se
--  agregan los 3 procedimientos de escritura que faltaban.
--
--  El Id de una patente debe coincidir EXACTAMENTE con el nombre
--  de un valor del enum PatenteEnum06AV (ver SER/Enums/PatenteEnum06AV.cs),
--  por eso se ingresa a mano en la pantalla (no se genera random como
--  en Roles/Familias) y queda bloqueado para edición una vez creada.
-- ============================================================

IF OBJECT_ID(N'dbo.sp_Patentes_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Patentes_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Patentes_Agregar
    @Id NVARCHAR(100),
    @Descripcion NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Patentes (Id, Descripcion) VALUES (@Id, @Descripcion);
END
GO

IF OBJECT_ID(N'dbo.sp_Patentes_Modificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Patentes_Modificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Patentes_Modificar
    @Id NVARCHAR(100),
    @Descripcion NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Patentes SET Descripcion = @Descripcion WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Patentes_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Patentes_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Patentes_Eliminar
    @Id NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Patentes WHERE Id = @Id;
END
GO

-- ############################################################
-- ##  06_seed_patente_gestion_patentes.sql
-- ############################################################
-- ============================================================
--  Seed: Patente de acceso a la nueva pantalla de Patentes
--
--    Rol "Administrador"
--     └── GestionarPatentes   (vía RolPatentes, patente directa)
--
--  Misma lógica que 04_seed_patentes_gestion_roles_familias.sql:
--  esta patente no habilita ninguna acción de negocio por sí misma,
--  solo decide si el botón/pantalla de Patentes se muestra en FRMMain.
-- ============================================================

BEGIN TRANSACTION;
BEGIN TRY

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'GestionarPatentes')
        INSERT INTO Patentes (Id, Descripcion) VALUES ('GestionarPatentes', 'Gestionar patentes');

    DECLARE @IdRolAdmin NVARCHAR(450);

    SELECT @IdRolAdmin = Id
    FROM Roles
    WHERE Descripcion = 'Administrador' OR Codigo = 'ADM';

    IF @IdRolAdmin IS NULL
    BEGIN
        RAISERROR('No se encontró el rol Administrador (buscado por Descripcion o Codigo=ADM).', 16, 1);
    END

    IF NOT EXISTS (SELECT 1 FROM RolPatentes WHERE IdRol = @IdRolAdmin AND IdPatente = 'GestionarPatentes')
        INSERT INTO RolPatentes (IdRol, IdPatente) VALUES (@IdRolAdmin, 'GestionarPatentes');

    COMMIT TRANSACTION;
    PRINT 'Seed de GestionarPatentes completado correctamente.';

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    PRINT 'Error en el seed: ' + ERROR_MESSAGE();
    THROW;
END CATCH;
GO

-- ############################################################
-- ##  07_sp_roles.sql
-- ############################################################
-- ============================================================
--  07_sp_roles.sql  —  Procedimientos de la entidad Roles.
--  Consumidos por DAL/RolesDAL06AV.cs (EjecutarSP / EjecutarSPNonQuery).
--  Los nombres de columnas devueltos (Id, Descripcion, Codigo)
--  coinciden con lo que espera MPP/RolesMPP06AV.cs.
-- ============================================================

IF OBJECT_ID(N'dbo.sp_Roles_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Descripcion, Codigo FROM Roles ORDER BY Descripcion;
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_ObtenerPorId', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_ObtenerPorId AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_ObtenerPorId
    @Id NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Descripcion, Codigo FROM Roles WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_Agregar
    @Id          NVARCHAR(450),
    @Descripcion NVARCHAR(255),
    @Codigo      NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Roles (Id, Descripcion, Codigo) VALUES (@Id, @Descripcion, @Codigo);
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_Modificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_Modificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_Modificar
    @Id          NVARCHAR(450),
    @Descripcion NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Roles SET Descripcion = @Descripcion WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_Eliminar
    @Id NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    -- Se limpian primero las relaciones para no violar las FK.
    DELETE FROM RolPatentes  WHERE IdRol = @Id;
    DELETE FROM RolFamilias  WHERE IdRol = @Id;
    DELETE FROM Roles        WHERE Id    = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_ObtenerPatentes', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_ObtenerPatentes AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_ObtenerPatentes
    @IdRol NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.Id, p.Descripcion
    FROM   Patentes p
    INNER JOIN RolPatentes rp ON rp.IdPatente = p.Id
    WHERE  rp.IdRol = @IdRol;
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_AgregarPatente', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_AgregarPatente AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_AgregarPatente
    @IdRol     NVARCHAR(450),
    @IdPatente NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM RolPatentes WHERE IdRol = @IdRol AND IdPatente = @IdPatente)
        INSERT INTO RolPatentes (IdRol, IdPatente) VALUES (@IdRol, @IdPatente);
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_QuitarPatente', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_QuitarPatente AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_QuitarPatente
    @IdRol     NVARCHAR(450),
    @IdPatente NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM RolPatentes WHERE IdRol = @IdRol AND IdPatente = @IdPatente;
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_ObtenerFamilias', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_ObtenerFamilias AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_ObtenerFamilias
    @IdRol NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT f.Id, f.Descripcion
    FROM   Familias f
    INNER JOIN RolFamilias rf ON rf.IdFamilia = f.Id
    WHERE  rf.IdRol = @IdRol;
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_AgregarFamilia', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_AgregarFamilia AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_AgregarFamilia
    @IdRol     NVARCHAR(450),
    @IdFamilia NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM RolFamilias WHERE IdRol = @IdRol AND IdFamilia = @IdFamilia)
        INSERT INTO RolFamilias (IdRol, IdFamilia) VALUES (@IdRol, @IdFamilia);
END
GO

IF OBJECT_ID(N'dbo.sp_Roles_QuitarFamilia', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Roles_QuitarFamilia AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Roles_QuitarFamilia
    @IdRol     NVARCHAR(450),
    @IdFamilia NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM RolFamilias WHERE IdRol = @IdRol AND IdFamilia = @IdFamilia;
END
GO

PRINT 'Procedimientos de Roles creados/actualizados.';
GO

-- ############################################################
-- ##  07_tabla_dv.sql
-- ############################################################
-- ============================================================
--  Tabla DV: almacena el Dígito Verificador Horizontal (DVH) y
--  Vertical (DVV) de cada tabla protegida de la base.
--
--  El DVH/DVV de la BASE DE DATOS es la suma de los dígitos de
--  todas las filas de esta tabla (se calcula en memoria, no se
--  guarda una fila aparte).
--
--  La aplicación también crea esta tabla automáticamente si no
--  existe (IntegridadDAL06AV.AsegurarEstructura), este script es
--  para poder inicializarla manualmente.
-- ============================================================

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'DV')
BEGIN
    CREATE TABLE DV (
        Tabla NVARCHAR(128) NOT NULL PRIMARY KEY,
        DVH   NVARCHAR(64)  NOT NULL,
        DVV   NVARCHAR(64)  NOT NULL
    );
END
GO

-- ############################################################
-- ##  08_patente_reparacion_dv.sql
-- ############################################################
-- ============================================================
--  Patente 'RepararIntegridad': habilita el GUI de Reparación
--  del Dígito Verificador cuando la REVISIÓN del Login detecta
--  una inconsistencia de datos.
--
--  IMPORTANTE: el Id debe ser EXACTAMENTE 'RepararIntegridad'
--  porque coincide con PatenteEnum06AV.RepararIntegridad
--  (convención del sistema: Id de la patente == nombre del enum).
-- ============================================================

-- 1) Alta de la patente
IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'RepararIntegridad')
    INSERT INTO Patentes (Id, Descripcion)
    VALUES ('RepararIntegridad', 'Reparar integridad de datos (DV)');

-- 2) Asignarla al/los rol(es) que deban poder reparar.
--    Por defecto: todos los roles cuya descripción sea 'Administrador'.
INSERT INTO RolPatentes (IdRol, IdPatente)
SELECT r.Id, 'RepararIntegridad'
FROM Roles r
WHERE r.Descripcion = 'Administrador'
  AND NOT EXISTS (
      SELECT 1 FROM RolPatentes rp
      WHERE rp.IdRol = r.Id AND rp.IdPatente = 'RepararIntegridad'
  );

-- --- Alternativa: asignar a un rol puntual por Id ---
-- INSERT INTO RolPatentes (IdRol, IdPatente)
-- SELECT '123456789012345678901234567890', 'RepararIntegridad'
-- WHERE NOT EXISTS (
--     SELECT 1 FROM RolPatentes
--     WHERE IdRol = '123456789012345678901234567890'
--       AND IdPatente = 'RepararIntegridad');

-- Verificación
SELECT r.Descripcion AS Rol, rp.IdPatente
FROM RolPatentes rp
JOIN Roles r ON r.Id = rp.IdRol
WHERE rp.IdPatente = 'RepararIntegridad';
GO

-- ############################################################
-- ##  08_sp_familias.sql
-- ############################################################
-- ============================================================
--  08_sp_familias.sql  —  Procedimientos de la entidad Familias.
--  Consumidos por DAL/FamiliaDAL06AV.cs.
-- ============================================================

IF OBJECT_ID(N'dbo.sp_Familias_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Descripcion FROM Familias ORDER BY Descripcion;
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_ObtenerPorId', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_ObtenerPorId AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_ObtenerPorId
    @Id NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Descripcion FROM Familias WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_Agregar
    @Id          NVARCHAR(450),
    @Descripcion NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Familias (Id, Descripcion) VALUES (@Id, @Descripcion);
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_Modificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_Modificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_Modificar
    @Id          NVARCHAR(450),
    @Descripcion NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Familias SET Descripcion = @Descripcion WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_Eliminar
    @Id NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    -- Se limpian las relaciones donde participa la familia.
    DELETE FROM FamiliaPatentes WHERE IdFamilia = @Id;
    DELETE FROM FamiliaFamilias WHERE IdPadre   = @Id OR IdHijo = @Id;
    DELETE FROM RolFamilias     WHERE IdFamilia = @Id;
    DELETE FROM Familias        WHERE Id        = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_ObtenerPatentes', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_ObtenerPatentes AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_ObtenerPatentes
    @IdFamilia NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.Id, p.Descripcion
    FROM   Patentes p
    INNER JOIN FamiliaPatentes fp ON fp.IdPatente = p.Id
    WHERE  fp.IdFamilia = @IdFamilia;
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_AgregarPatente', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_AgregarPatente AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_AgregarPatente
    @IdFamilia NVARCHAR(450),
    @IdPatente NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM FamiliaPatentes WHERE IdFamilia = @IdFamilia AND IdPatente = @IdPatente)
        INSERT INTO FamiliaPatentes (IdFamilia, IdPatente) VALUES (@IdFamilia, @IdPatente);
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_QuitarPatente', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_QuitarPatente AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_QuitarPatente
    @IdFamilia NVARCHAR(450),
    @IdPatente NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM FamiliaPatentes WHERE IdFamilia = @IdFamilia AND IdPatente = @IdPatente;
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_ObtenerSubfamilias', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_ObtenerSubfamilias AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_ObtenerSubfamilias
    @IdPadre NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT f.Id, f.Descripcion
    FROM   Familias f
    INNER JOIN FamiliaFamilias ff ON ff.IdHijo = f.Id
    WHERE  ff.IdPadre = @IdPadre;
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_AgregarSubfamilia', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_AgregarSubfamilia AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_AgregarSubfamilia
    @IdPadre NVARCHAR(450),
    @IdHijo  NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM FamiliaFamilias WHERE IdPadre = @IdPadre AND IdHijo = @IdHijo)
        INSERT INTO FamiliaFamilias (IdPadre, IdHijo) VALUES (@IdPadre, @IdHijo);
END
GO

IF OBJECT_ID(N'dbo.sp_Familias_QuitarSubfamilia', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Familias_QuitarSubfamilia AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Familias_QuitarSubfamilia
    @IdPadre NVARCHAR(450),
    @IdHijo  NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM FamiliaFamilias WHERE IdPadre = @IdPadre AND IdHijo = @IdHijo;
END
GO

PRINT 'Procedimientos de Familias creados/actualizados.';
GO

-- ############################################################
-- ##  09_fix_patentes_duplicadas_rol.sql
-- ############################################################
-- ============================================================
--  Fix de patentes DIRECTAS duplicadas en un rol.
--
--  Problema: se agregaron patentes directas (RolPatentes) que el
--  rol YA aporta a través de sus familias. El modelo no permite
--  la misma patente dos veces en un rol, así que al cargar el rol
--  la app lanza excepción.
--
--  Este script borra SOLO las patentes directas que ya están
--  cubiertas por las familias del rol (las verdaderas duplicadas),
--  conservando cualquier patente directa legítima.
-- ============================================================

DECLARE @IdRol NVARCHAR(50) = '123456789012345678901234567890';

-- 1) DIAGNÓSTICO: ver qué patentes directas están duplicadas vía familias
;WITH FamiliasDelRol AS (
    SELECT rf.IdFamilia
    FROM RolFamilias rf
    WHERE rf.IdRol = @IdRol
    UNION ALL
    SELECT ff.IdHijo
    FROM FamiliaFamilias ff
    INNER JOIN FamiliasDelRol f ON f.IdFamilia = ff.IdPadre
)
SELECT DISTINCT rp.IdPatente AS PatenteDirectaDuplicada
FROM RolPatentes rp
INNER JOIN FamiliaPatentes fp ON fp.IdPatente = rp.IdPatente
INNER JOIN FamiliasDelRol fr  ON fr.IdFamilia = fp.IdFamilia
WHERE rp.IdRol = @IdRol
OPTION (MAXRECURSION 1000);

-- 2) FIX: borrar esas duplicadas
;WITH FamiliasDelRol AS (
    SELECT rf.IdFamilia
    FROM RolFamilias rf
    WHERE rf.IdRol = @IdRol
    UNION ALL
    SELECT ff.IdHijo
    FROM FamiliaFamilias ff
    INNER JOIN FamiliasDelRol f ON f.IdFamilia = ff.IdPadre
)
DELETE rp
FROM RolPatentes rp
INNER JOIN FamiliaPatentes fp ON fp.IdPatente = rp.IdPatente
INNER JOIN FamiliasDelRol fr  ON fr.IdFamilia = fp.IdFamilia
WHERE rp.IdRol = @IdRol
OPTION (MAXRECURSION 1000);

-- --- Alternativa DRÁSTICA: borrar TODAS las patentes directas del rol ---
-- (útil si el rol recibe todo por familias y no querés patentes directas)
-- DELETE FROM RolPatentes WHERE IdRol = '123456789012345678901234567890';
GO

-- ############################################################
-- ##  09_sp_patentes_lectura.sql
-- ############################################################
-- ============================================================
--  09_sp_patentes_lectura.sql  —  Lectura de Patentes.
--  Los de escritura (Agregar/Modificar/Eliminar) están en
--  05_sp_patentes_crud.sql. Acá van los de solo lectura que
--  consume DAL/PatentesDAL06AV.cs.
-- ============================================================

IF OBJECT_ID(N'dbo.sp_Patentes_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Patentes_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Patentes_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Descripcion FROM Patentes ORDER BY Descripcion;
END
GO

IF OBJECT_ID(N'dbo.sp_Patentes_ObtenerPorId', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Patentes_ObtenerPorId AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Patentes_ObtenerPorId
    @Id NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Descripcion FROM Patentes WHERE Id = @Id;
END
GO

PRINT 'Procedimientos de lectura de Patentes creados/actualizados.';
GO

-- ############################################################
-- ##  10_seed_admin.sql
-- ############################################################
-- ============================================================
--  10_seed_admin.sql  —  Usuario administrador inicial.
--
--  Crea un usuario administrador para poder entrar al sistema
--  recién instalado. Si ya existe algún usuario con ese Login o
--  DNI, no hace nada (idempotente).
--
--  Credenciales iniciales:
--     Login:      admin
--     Contraseña: Admin1234
--
--  La contraseña se guarda como hash SHA-256 en Base64, igual que
--  lo genera SER/Encriptador/EncriptacionSER06AV.cs. El usuario se
--  crea con DebeCambiarContrasenia = 1, así el sistema obliga a
--  cambiarla en el primer inicio de sesión.
-- ============================================================

SET NOCOUNT ON;

DECLARE @IdRolAdmin NVARCHAR(450);
SELECT @IdRolAdmin = Id
FROM   Roles
WHERE  Descripcion = 'Administrador' OR Codigo = 'ADM';

IF @IdRolAdmin IS NULL
BEGIN
    RAISERROR('No se encontró el rol Administrador. Ejecutá antes 02_seed_patentes_familias_rol.sql.', 16, 1);
    RETURN;
END

IF NOT EXISTS (SELECT 1 FROM Usuarios WHERE Login = 'admin' OR Dni = '99999999')
BEGIN
    INSERT INTO Usuarios
        (Dni, Nombre, Apellido, Email, IdRol, Activo, Bloqueado,
         Login, Contrasenia, DebeCambiarContrasenia, Idioma)
    VALUES
        ('99999999', 'Administrador', 'Sistema', 'admin@local',
         @IdRolAdmin, 1, 0, 'admin',
         'YP50QG5/NT7ZefNQ8vu2ouhpCl+n0bDDKYPR2LP5X2c=', 1, 'es');

    PRINT 'Usuario administrador inicial creado (login: admin / contraseña: Admin1234).';
END
ELSE
BEGIN
    PRINT 'El usuario administrador ya existía: no se creó de nuevo.';
END
GO

-- ############################################################
-- ##  11_seed_patente_reparar_integridad.sql
-- ############################################################
-- ============================================================
--  11_seed_patente_reparar_integridad.sql
--
--  Crea la patente 'RepararIntegridad' y la asigna al rol
--  Administrador para que el admin pueda abrir el GUI de Reparación
--  del Dígito Verificador cuando el Login detecta una inconsistencia.
--
--  IMPORTANTE — por qué se asigna DIRECTO al rol (RolPatentes) y con
--  búsqueda dinámica del Id:
--    El Id del rol Administrador NO es necesariamente el literal
--    'Administrador' (puede ser un código numérico, con Descripcion =
--    'Administrador' y Codigo = 'ADM'). Los seeds 04/06/27/28 asignan
--    sus patentes al rol encontrado por Descripcion/Codigo. Si esta
--    patente se colgara de la familia 'Administracion' (atada solo al
--    rol de Id literal 'Administrador'), quedaría en un rol DISTINTO al
--    que usa el usuario admin, y el admin no tendría RepararIntegridad.
--    Por eso se usa el MISMO patrón que los otros seeds: rol dinámico +
--    RolPatentes directo.
--
--  El Id de la patente debe coincidir EXACTAMENTE con el valor del enum
--  SER.PatenteEnum06AV.RepararIntegridad ("RepararIntegridad").
--
--  Idempotente y auto-reparador: si en una instalación previa la patente
--  quedó colgada de alguna familia del rol, la limpia para no duplicarla.
-- ============================================================

SET NOCOUNT ON;

-- 1) La patente en sí.
IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'RepararIntegridad')
    INSERT INTO Patentes (Id, Descripcion)
    VALUES ('RepararIntegridad', 'Reparar integridad (Dígito Verificador)');

-- 2) Id REAL del rol Administrador (mismo criterio que 04/06/27/28).
DECLARE @IdRolAdmin NVARCHAR(450);
SELECT @IdRolAdmin = Id
FROM   Roles
WHERE  Descripcion = 'Administrador' OR Codigo = 'ADM';

IF @IdRolAdmin IS NULL
BEGIN
    RAISERROR('No se encontró el rol Administrador (Descripcion o Codigo=ADM). Ejecutá antes 02_seed_patentes_familias_rol.sql.', 16, 1);
    RETURN;
END

-- 3) Auto-reparación: quitar la patente de CUALQUIER familia del árbol del
--    rol, para que al asignarla directa no quede duplicada ("ya contenida en
--    este rol"). Cubre instalaciones viejas donde se colgaba de 'Administracion'.
;WITH FamiliasDelRol AS (
    SELECT rf.IdFamilia AS Id
    FROM   RolFamilias rf
    WHERE  rf.IdRol = @IdRolAdmin
    UNION ALL
    SELECT ff.IdHijo
    FROM   FamiliaFamilias ff
    INNER JOIN FamiliasDelRol f ON f.Id = ff.IdPadre
)
DELETE fp
FROM   FamiliaPatentes fp
INNER JOIN FamiliasDelRol fr ON fr.Id = fp.IdFamilia
WHERE  fp.IdPatente = 'RepararIntegridad'
OPTION (MAXRECURSION 1000);

-- 4) Asignación DIRECTA al rol (igual que GestionarRoles, GestionarPatentes, etc.).
IF NOT EXISTS (SELECT 1 FROM RolPatentes
               WHERE IdRol = @IdRolAdmin AND IdPatente = 'RepararIntegridad')
    INSERT INTO RolPatentes (IdRol, IdPatente)
    VALUES (@IdRolAdmin, 'RepararIntegridad');

PRINT 'Patente RepararIntegridad creada y asignada directamente al rol Administrador.';
GO

-- ############################################################
-- ##  19_pk_naturales_migracion.sql
-- ############################################################
-- ============================================================
--  19: sin efecto. Este script migraba a claves primarias naturales;
--  se revirtio la idea (las tablas vuelven a tener Id autonumerico).
--  Borrar este archivo cuando se pueda (el instalador ignora el contenido).
-- ============================================================
PRINT '>>> 19: sin efecto (PK naturales revertidas).';
GO

-- ############################################################
-- ##  20_pcfactory_clientes.sql
-- ############################################################
-- ============================================================
--  20_pcfactory_clientes.sql
--  Tabla Clientes (PC Factory) + procedimientos ABM.
--  Consumidos por DAL/ClientesDAL06AV.cs (EjecutarSP / EjecutarSPNonQuery).
--  Los nombres de columnas coinciden con MPP/ClientesMPP06AV.cs.
-- ============================================================

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Clientes')
CREATE TABLE Clientes (
    Dni       NVARCHAR(20)  NOT NULL PRIMARY KEY,
    Nombre    NVARCHAR(100) NOT NULL,
    Apellido  NVARCHAR(100) NOT NULL,
    Telefono  NVARCHAR(50)  NULL,
    Direccion NVARCHAR(200) NULL
);
GO

IF OBJECT_ID(N'dbo.sp_Clientes_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Clientes_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Clientes_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Dni, Nombre, Apellido, Telefono, Direccion
    FROM   Clientes
    ORDER BY Apellido, Nombre;
END
GO

IF OBJECT_ID(N'dbo.sp_Clientes_ObtenerPorDni', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Clientes_ObtenerPorDni AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Clientes_ObtenerPorDni
    @Dni NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Dni, Nombre, Apellido, Telefono, Direccion
    FROM   Clientes
    WHERE  Dni = @Dni;
END
GO

IF OBJECT_ID(N'dbo.sp_Clientes_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Clientes_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Clientes_Agregar
    @Dni       NVARCHAR(20),
    @Nombre    NVARCHAR(100),
    @Apellido  NVARCHAR(100),
    @Telefono  NVARCHAR(50),
    @Direccion NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Clientes (Dni, Nombre, Apellido, Telefono, Direccion)
    VALUES (@Dni, @Nombre, @Apellido, @Telefono, @Direccion);
END
GO

IF OBJECT_ID(N'dbo.sp_Clientes_Modificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Clientes_Modificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Clientes_Modificar
    @Dni       NVARCHAR(20),
    @Nombre    NVARCHAR(100),
    @Apellido  NVARCHAR(100),
    @Telefono  NVARCHAR(50),
    @Direccion NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Clientes
    SET    Nombre = @Nombre, Apellido = @Apellido,
           Telefono = @Telefono, Direccion = @Direccion
    WHERE  Dni = @Dni;
END
GO

IF OBJECT_ID(N'dbo.sp_Clientes_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Clientes_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Clientes_Eliminar
    @Dni NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Clientes WHERE Dni = @Dni;
END
GO

PRINT 'Tabla Clientes y procedimientos ABM creados/actualizados.';
GO

-- ############################################################
-- ##  21_pcfactory_componentes.sql
-- ############################################################
-- ============================================================
--  21_pcfactory_componentes.sql
--  Tabla Componentes (PC Factory) + procedimientos ABM.
--  Tipo se guarda como int (ordinal del enum BE.TipoComponente06AV).
--
--  STOCK EN DOS NIVELES (RFN1):
--    Stock : unidades físicas en depósito.
--    StockReservado  : unidades comprometidas por ventas registradas cuya
--                      orden de producción todavía no se cerró.
--    Stock libre      = Stock - StockReservado  (lo vendible).
--
--  La venta RESERVA (CU01) y el cierre de la orden de producción CONSUME
--  la reserva descontando el stock físico (CU06, componentes efectivamente
--  utilizados). Anular la venta LIBERA la reserva.
--
--  BAJA LÓGICA (bitácora de cambios):
--    Bit_Lo_Bo = 0 → componente vigente;  Bit_Lo_Bo = 1 → dado de baja.
--    El borrado FÍSICO está prohibido por el trigger TR_Componentes_BloquearDelete
--    (ver 29_pcfactory_bitacora_componentes.sql): sp_Componentes_Eliminar hace
--    baja lógica. Los listados devuelven solo los vigentes; ObtenerPorCodigo
--    devuelve también los dados de baja para poder detectar códigos repetidos.
-- ============================================================

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Componentes')
CREATE TABLE Componentes (
    Codigo          NVARCHAR(50)   NOT NULL PRIMARY KEY,
    Descripcion     NVARCHAR(200)  NOT NULL,
    Tipo            INT            NOT NULL,
    Marca           NVARCHAR(100)  NULL,
    Modelo          NVARCHAR(100)  NULL,
    PrecioUnitario  DECIMAL(12,2)  NOT NULL CONSTRAINT DF_Comp_Precio DEFAULT (0),
    Stock           INT            NOT NULL CONSTRAINT DF_Comp_Stock   DEFAULT (0),
    StockMinimo     INT            NOT NULL CONSTRAINT DF_Comp_StockMin DEFAULT (0),
    StockReservado  INT            NOT NULL CONSTRAINT DF_Comp_Reserva DEFAULT (0),
    Bit_Lo_Bo       BIT            NOT NULL CONSTRAINT DF_Comp_BitLoBo DEFAULT (0)
);
GO

-- Alta de la columna en bases creadas con una versión anterior del script.
IF NOT EXISTS (SELECT 1 FROM sys.columns
               WHERE object_id = OBJECT_ID('Componentes') AND name = 'StockMinimo')
    ALTER TABLE Componentes
        ADD StockMinimo INT NOT NULL CONSTRAINT DF_Comp_StockMin DEFAULT (0);
GO

IF NOT EXISTS (SELECT 1 FROM sys.columns
               WHERE object_id = OBJECT_ID('Componentes') AND name = 'StockReservado')
    ALTER TABLE Componentes
        ADD StockReservado INT NOT NULL CONSTRAINT DF_Comp_Reserva DEFAULT (0);
GO

-- Baja lógica: reemplaza al borrado físico (ver 29_pcfactory_bitacora_componentes.sql).
IF NOT EXISTS (SELECT 1 FROM sys.columns
               WHERE object_id = OBJECT_ID('Componentes') AND name = 'Bit_Lo_Bo')
    ALTER TABLE Componentes
        ADD Bit_Lo_Bo BIT NOT NULL CONSTRAINT DF_Comp_BitLoBo DEFAULT (0);
GO

IF OBJECT_ID(N'dbo.sp_Componentes_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Codigo, Descripcion, Tipo, Marca, Modelo, PrecioUnitario,
           Stock, StockMinimo, StockReservado, Bit_Lo_Bo
    FROM   Componentes
    WHERE  Bit_Lo_Bo = 0
    ORDER BY Descripcion;
END
GO

IF OBJECT_ID(N'dbo.sp_Componentes_ObtenerPorCodigo', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_ObtenerPorCodigo AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_ObtenerPorCodigo
    @Codigo NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    -- Sin filtro de Bit_Lo_Bo a propósito: la BLL necesita ver el componente
    -- dado de baja para no permitir dar de alta otro con el mismo código.
    SELECT Codigo, Descripcion, Tipo, Marca, Modelo, PrecioUnitario,
           Stock, StockMinimo, StockReservado, Bit_Lo_Bo
    FROM   Componentes WHERE Codigo = @Codigo;
END
GO

IF OBJECT_ID(N'dbo.sp_Componentes_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_Agregar
    @Codigo NVARCHAR(50), @Descripcion NVARCHAR(200), @Tipo INT,
    @Marca NVARCHAR(100), @Modelo NVARCHAR(100),
    @PrecioUnitario DECIMAL(12,2), @Stock INT, @StockMinimo INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Componentes (Codigo, Descripcion, Tipo, Marca, Modelo, PrecioUnitario, Stock, StockMinimo)
    VALUES (@Codigo, @Descripcion, @Tipo, @Marca, @Modelo, @PrecioUnitario, @Stock, @StockMinimo);
END
GO

IF OBJECT_ID(N'dbo.sp_Componentes_Modificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_Modificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_Modificar
    @Codigo NVARCHAR(50), @Descripcion NVARCHAR(200), @Tipo INT,
    @Marca NVARCHAR(100), @Modelo NVARCHAR(100),
    @PrecioUnitario DECIMAL(12,2), @Stock INT, @StockMinimo INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Componentes
    SET Descripcion = @Descripcion, Tipo = @Tipo, Marca = @Marca, Modelo = @Modelo,
        PrecioUnitario = @PrecioUnitario, Stock = @Stock, StockMinimo = @StockMinimo
    WHERE Codigo = @Codigo;
END
GO

-- Baja lógica: única forma de "borrar" un componente. El trigger
-- TR_Componentes_BloquearDelete (29_pcfactory_bitacora_componentes.sql) impide
-- el DELETE físico, y el trigger de UPDATE deja la baja asentada en Componentes_C.
IF OBJECT_ID(N'dbo.sp_Componentes_BajaLogica', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_BajaLogica AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_BajaLogica
    @Codigo NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Componentes WHERE Codigo = @Codigo)
        THROW 51004, 'El componente indicado no existe.', 1;

    UPDATE Componentes
    SET    Bit_Lo_Bo = 1
    WHERE  Codigo = @Codigo AND Bit_Lo_Bo = 0;
END
GO

-- Reactivación manual (deshace la baja lógica sin restaurar una versión vieja).
IF OBJECT_ID(N'dbo.sp_Componentes_Reactivar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_Reactivar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_Reactivar
    @Codigo NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Componentes WHERE Codigo = @Codigo)
        THROW 51005, 'El componente indicado no existe.', 1;

    UPDATE Componentes
    SET    Bit_Lo_Bo = 0
    WHERE  Codigo = @Codigo AND Bit_Lo_Bo = 1;
END
GO

-- Se conserva el nombre Eliminar para no romper a la DAL, pero ya no borra:
-- delega en la baja lógica.
IF OBJECT_ID(N'dbo.sp_Componentes_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_Eliminar
    @Codigo NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC sp_Componentes_BajaLogica @Codigo;
END
GO

-- ── Stock: reservar / liberar / consumir ─────────────────────

-- CU01: al registrar la venta se reservan las unidades necesarias.
-- Solo reserva si hay stock LIBRE suficiente; si no, no toca nada y avisa.
IF OBJECT_ID(N'dbo.sp_Componentes_ReservarStock', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_ReservarStock AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_ReservarStock
    @Codigo   NVARCHAR(50),
    @Cantidad INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Componentes
    SET    StockReservado = StockReservado + @Cantidad
    WHERE  Codigo = @Codigo
      AND (Stock - StockReservado) >= @Cantidad;

    IF @@ROWCOUNT = 0
        THROW 51001, 'Stock libre insuficiente o componente inexistente al reservar.', 1;
END
GO

-- Devuelve unidades reservadas al stock libre (venta anulada o compensación de una venta que no se grabó).
IF OBJECT_ID(N'dbo.sp_Componentes_LiberarReserva', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_LiberarReserva AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_LiberarReserva
    @Codigo   NVARCHAR(50),
    @Cantidad INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Componentes
    SET    StockReservado = CASE WHEN StockReservado - @Cantidad < 0
                                 THEN 0 ELSE StockReservado - @Cantidad END
    WHERE  Codigo = @Codigo;
END
GO

-- CU06: al cerrar la orden se descuenta el stock físico de los componentes
-- efectivamente utilizados y se libera la reserva correspondiente.
IF OBJECT_ID(N'dbo.sp_Componentes_ConsumirReserva', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_ConsumirReserva AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_ConsumirReserva
    @Codigo   NVARCHAR(50),
    @Cantidad INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Componentes
    SET    Stock = Stock - @Cantidad,
           StockReservado  = CASE WHEN StockReservado - @Cantidad < 0
                                  THEN 0 ELSE StockReservado - @Cantidad END
    WHERE  Codigo = @Codigo AND Stock >= @Cantidad;

    IF @@ROWCOUNT = 0
        THROW 51002, 'Stock insuficiente o componente inexistente al consumir la reserva.', 1;
END
GO

-- Descuento directo de stock (se mantiene por compatibilidad con RFN2 / ajustes).
IF OBJECT_ID(N'dbo.sp_Componentes_DescontarStock', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_DescontarStock AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_DescontarStock
    @Codigo   NVARCHAR(50),
    @Cantidad INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Componentes
    SET    Stock = Stock - @Cantidad
    WHERE  Codigo = @Codigo AND Stock >= @Cantidad;

    IF @@ROWCOUNT = 0
        THROW 51000, 'Stock insuficiente o componente inexistente al descontar stock.', 1;
END
GO

-- ── RFN2: reposición ─────────────────────────────────────────

-- Componentes que llegaron al mínimo: disparan la orden de compra.
IF OBJECT_ID(N'dbo.sp_Componentes_ObtenerBajoStock', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_ObtenerBajoStock AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_ObtenerBajoStock
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Codigo, Descripcion, Tipo, Marca, Modelo, PrecioUnitario,
           Stock, StockMinimo, StockReservado, Bit_Lo_Bo
    FROM   Componentes
    WHERE  Stock <= StockMinimo
      AND  Bit_Lo_Bo = 0
    ORDER BY Descripcion;
END
GO

-- Suma al stock lo efectivamente recibido del proveedor (cierre de la orden de compra).
IF OBJECT_ID(N'dbo.sp_Componentes_SumarStock', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Componentes_SumarStock AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Componentes_SumarStock
    @Codigo   NVARCHAR(50),
    @Cantidad INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Componentes SET Stock = Stock + @Cantidad WHERE Codigo = @Codigo;

    IF @@ROWCOUNT = 0
        THROW 51003, 'Componente inexistente al sumar stock.', 1;
END
GO

PRINT 'Tabla Componentes y procedimientos ABM creados/actualizados.';
GO

-- ############################################################
-- ##  23_pcfactory_proveedores.sql
-- ############################################################
-- ============================================================
--  23_pcfactory_proveedores.sql
--  Tabla Proveedores (PC Factory) + procedimientos ABM.
--  Id es autonumérico; el Agregar devuelve el Id generado.
-- ============================================================

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Proveedores')
CREATE TABLE Proveedores (
    Id        INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Nombre    NVARCHAR(150) NOT NULL,
    Cuit      NVARCHAR(20)  NOT NULL,
    Email     NVARCHAR(150) NULL,
    Telefono  NVARCHAR(50)  NULL,
    Direccion NVARCHAR(200) NULL,
    CONSTRAINT UQ_Proveedores_Cuit UNIQUE (Cuit)
);
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Cuit, Email, Telefono, Direccion FROM Proveedores ORDER BY Nombre;
END
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_ObtenerPorId', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_ObtenerPorId AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_ObtenerPorId
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Cuit, Email, Telefono, Direccion FROM Proveedores WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_ObtenerPorCuit', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_ObtenerPorCuit AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_ObtenerPorCuit
    @Cuit NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Cuit, Email, Telefono, Direccion FROM Proveedores WHERE Cuit = @Cuit;
END
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_Agregar
    @Nombre NVARCHAR(150), @Cuit NVARCHAR(20), @Email NVARCHAR(150),
    @Telefono NVARCHAR(50), @Direccion NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Proveedores (Nombre, Cuit, Email, Telefono, Direccion)
    VALUES (@Nombre, @Cuit, @Email, @Telefono, @Direccion);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS NuevoId;
END
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_Modificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_Modificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_Modificar
    @Id INT, @Nombre NVARCHAR(150), @Cuit NVARCHAR(20), @Email NVARCHAR(150),
    @Telefono NVARCHAR(50), @Direccion NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Proveedores
    SET Nombre = @Nombre, Cuit = @Cuit, Email = @Email,
        Telefono = @Telefono, Direccion = @Direccion
    WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_Eliminar
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Proveedores WHERE Id = @Id;
END
GO

PRINT 'Tabla Proveedores y procedimientos ABM creados/actualizados.';
GO

-- ############################################################
-- ##  24_pcfactory_lineas.sql
-- ############################################################
-- ============================================================
--  24_pcfactory_lineas.sql
--  Tabla LineasEnsamblaje (PC Factory) + procedimientos ABM.
-- ============================================================

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'LineasEnsamblaje')
CREATE TABLE LineasEnsamblaje (
    Id          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Nombre      NVARCHAR(100) NOT NULL,
    Descripcion NVARCHAR(200) NULL,
    Disponible  BIT NOT NULL CONSTRAINT DF_Linea_Disp DEFAULT (1)
);
GO

IF OBJECT_ID(N'dbo.sp_Lineas_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Lineas_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Lineas_ObtenerTodas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Descripcion, Disponible FROM LineasEnsamblaje ORDER BY Nombre;
END
GO

IF OBJECT_ID(N'dbo.sp_Lineas_ObtenerPorId', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Lineas_ObtenerPorId AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Lineas_ObtenerPorId
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Descripcion, Disponible FROM LineasEnsamblaje WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Lineas_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Lineas_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Lineas_Agregar
    @Nombre NVARCHAR(100), @Descripcion NVARCHAR(200), @Disponible BIT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO LineasEnsamblaje (Nombre, Descripcion, Disponible)
    VALUES (@Nombre, @Descripcion, @Disponible);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS NuevoId;
END
GO

IF OBJECT_ID(N'dbo.sp_Lineas_Modificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Lineas_Modificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Lineas_Modificar
    @Id INT, @Nombre NVARCHAR(100), @Descripcion NVARCHAR(200), @Disponible BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE LineasEnsamblaje
    SET Nombre = @Nombre, Descripcion = @Descripcion, Disponible = @Disponible
    WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Lineas_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Lineas_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Lineas_Eliminar
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM LineasEnsamblaje WHERE Id = @Id;
END
GO

PRINT 'Tabla LineasEnsamblaje y procedimientos ABM creados/actualizados.';
GO

-- ############################################################
-- ##  25_pcfactory_produccion.sql
-- ############################################################
-- ============================================================
--  25_pcfactory_produccion.sql   (RFN1: VENTA y PRODUCCIÓN)
--
--  MODELO SEPARADO EN DOS DOCUMENTOS
--  ---------------------------------
--   1) VENTA (Ventas + Pagos)         → la registra el RECEPCIONISTA.
--      Cliente + computadora (estándar o armada en el momento) + seña
--      del 50% + saldo final al retirar.
--   2) ORDEN DE PRODUCCIÓN            → la registra el GERENTE sobre una
--      venta YA SEÑADA, con la fecha de entrega comprometida, y avanza
--      por planificación, ensamblaje, cierre con control de calidad y
--      entrega.
--
--  La orden NO duplica cliente ni computadora: apunta a la venta.
--
--  Estados de VENTA (int):  0 Pendiente, 1 Señada, 2 EnProduccion,
--                           3 Entregada, 4 Anulada.
--  Estados de OP (int):     0 Pendiente, 1 Planificada, 2 EnEnsamblaje,
--                           3 Finalizada, 4 Entregada, 5 EnRevision.
--  Tipo de pago (int):      0 Sena, 1 SaldoFinal.
--  Forma de pago (int):     0 Efectivo, 1 Transferencia, 2 Tarjeta.
-- ============================================================

-- ── Computadora solicitada (estándar o personalizada) ────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Computadoras')
CREATE TABLE Computadoras (
    Id                INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Nombre            NVARCHAR(150) NULL,
    TipoConfiguracion INT           NOT NULL,   -- 0 Estandar, 1 Personalizada
    PrecioTotal       DECIMAL(12,2) NOT NULL CONSTRAINT DF_Comp_Prec DEFAULT (0)
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'ComputadoraComponentes')
CREATE TABLE ComputadoraComponentes (
    IdComputadora    INT          NOT NULL,
    CodigoComponente NVARCHAR(50) NOT NULL,
    Cantidad         INT          NOT NULL CONSTRAINT DF_CompComp_Cant DEFAULT (1),
    CONSTRAINT PK_CompComp PRIMARY KEY (IdComputadora, CodigoComponente),
    CONSTRAINT FK_CompComp_Comp FOREIGN KEY (IdComputadora) REFERENCES Computadoras(Id),
    CONSTRAINT FK_CompComp_Componente FOREIGN KEY (CodigoComponente) REFERENCES Componentes(Codigo)
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.columns
               WHERE object_id = OBJECT_ID('ComputadoraComponentes') AND name = 'Cantidad')
    ALTER TABLE ComputadoraComponentes
        ADD Cantidad INT NOT NULL CONSTRAINT DF_CompComp_Cant DEFAULT (1);
GO

-- ── VENTA (CU01) ─────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Ventas')
CREATE TABLE Ventas (
    NumeroVenta          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    DniCliente           NVARCHAR(20)  NOT NULL,
    IdComputadora        INT           NOT NULL,
    FechaVenta           DATETIME      NOT NULL CONSTRAINT DF_Venta_Fecha DEFAULT (GETDATE()),
    FechaEntregaEstimada DATE          NOT NULL,
    Estado               INT           NOT NULL CONSTRAINT DF_Venta_Estado DEFAULT (0),
    UsuarioRegistro      NVARCHAR(150) NULL,
    CONSTRAINT FK_Venta_Cliente     FOREIGN KEY (DniCliente)    REFERENCES Clientes(Dni),
    CONSTRAINT FK_Venta_Computadora FOREIGN KEY (IdComputadora) REFERENCES Computadoras(Id)
);
GO

-- ── Pagos de la venta: seña (CU03) y saldo final (CU07) ──────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Pagos')
CREATE TABLE Pagos (
    Id           INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    NumeroVenta  INT           NOT NULL,
    Tipo         INT           NOT NULL,   -- 0 Sena, 1 SaldoFinal
    NumeroRecibo NVARCHAR(30)  NULL,
    Monto        DECIMAL(12,2) NOT NULL,
    FormaPago    INT           NOT NULL CONSTRAINT DF_Pago_Forma DEFAULT (0),
    Referencia   NVARCHAR(100) NULL,
    Fecha        DATETIME      NOT NULL CONSTRAINT DF_Pago_Fecha DEFAULT (GETDATE()),
    Usuario      NVARCHAR(150) NULL,
    CONSTRAINT FK_Pago_Venta FOREIGN KEY (NumeroVenta) REFERENCES Ventas(NumeroVenta)
);
GO

-- Una sola seña por venta.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_Pago_SenaUnica')
    CREATE UNIQUE INDEX UX_Pago_SenaUnica
        ON Pagos (NumeroVenta) WHERE Tipo = 0;
GO

-- ── ORDEN DE PRODUCCIÓN (CU04 → CU07) ────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'OrdenesProduccion')
CREATE TABLE OrdenesProduccion (
    NumeroOrden          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    NumeroVenta          INT           NOT NULL,
    FechaRegistro        DATETIME      NOT NULL CONSTRAINT DF_OP_FReg DEFAULT (GETDATE()),
    FechaEntregaEstimada DATE          NOT NULL,
    Estado               INT           NOT NULL CONSTRAINT DF_OP_Estado DEFAULT (0),
    -- Planificación (CU05)
    IdLinea              INT           NULL,
    FechaInicioPrevista  DATE          NULL,
    ResponsableTecnico   NVARCHAR(150) NULL,
    -- Cierre de producción (CU06)
    NumeroSerie          NVARCHAR(50)  NULL,
    FechaCierre          DATETIME      NULL,
    CcEncendido          BIT           NOT NULL CONSTRAINT DF_OP_CcEnc DEFAULT (0),
    CcConexiones         BIT           NOT NULL CONSTRAINT DF_OP_CcCon DEFAULT (0),
    CcSistemaOperativo   BIT           NOT NULL CONSTRAINT DF_OP_CcSO  DEFAULT (0),
    CcDrivers            BIT           NOT NULL CONSTRAINT DF_OP_CcDrv DEFAULT (0),
    CcObservaciones      NVARCHAR(500) NULL,
    CcFecha              DATETIME      NULL,
    CcResponsable        NVARCHAR(150) NULL,
    CONSTRAINT FK_OP_Venta FOREIGN KEY (NumeroVenta) REFERENCES Ventas(NumeroVenta),
    CONSTRAINT FK_OP_Linea FOREIGN KEY (IdLinea)     REFERENCES LineasEnsamblaje(Id),
    CONSTRAINT UQ_OP_Venta UNIQUE (NumeroVenta)      -- una orden por venta
);
GO

-- ============================================================
--  SPs · Computadora
-- ============================================================
-- Nota: 35_computadora_modelo_origen.sql redefine este SP y sp_Computadoras_ObtenerPorId
-- (agrega @IdModeloOrigen). Si corrés este script suelto, corré el 35 después.
IF OBJECT_ID(N'dbo.sp_Computadoras_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Computadoras_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Computadoras_Agregar
    @Nombre NVARCHAR(150), @TipoConfiguracion INT, @PrecioTotal DECIMAL(12,2)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Computadoras (Nombre, TipoConfiguracion, PrecioTotal)
    VALUES (@Nombre, @TipoConfiguracion, @PrecioTotal);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS NuevoId;
END
GO

IF OBJECT_ID(N'dbo.sp_Computadoras_AgregarComponente', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Computadoras_AgregarComponente AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Computadoras_AgregarComponente
    @IdComputadora INT, @CodigoComponente NVARCHAR(50), @Cantidad INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM ComputadoraComponentes
               WHERE IdComputadora = @IdComputadora AND CodigoComponente = @CodigoComponente)
        UPDATE ComputadoraComponentes
        SET    Cantidad = Cantidad + @Cantidad
        WHERE  IdComputadora = @IdComputadora AND CodigoComponente = @CodigoComponente;
    ELSE
        INSERT INTO ComputadoraComponentes (IdComputadora, CodigoComponente, Cantidad)
        VALUES (@IdComputadora, @CodigoComponente, @Cantidad);
END
GO

IF OBJECT_ID(N'dbo.sp_Computadoras_ObtenerComponentes', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Computadoras_ObtenerComponentes AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Computadoras_ObtenerComponentes
    @IdComputadora INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.Codigo, c.Descripcion, c.Tipo, c.Marca, c.Modelo, c.PrecioUnitario,
           c.Stock, c.StockReservado, cc.Cantidad
    FROM   Componentes c
    INNER JOIN ComputadoraComponentes cc ON cc.CodigoComponente = c.Codigo
    WHERE  cc.IdComputadora = @IdComputadora
    ORDER BY c.Tipo, c.Descripcion;
END
GO

IF OBJECT_ID(N'dbo.sp_Computadoras_ObtenerPorId', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Computadoras_ObtenerPorId AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Computadoras_ObtenerPorId
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, TipoConfiguracion, PrecioTotal FROM Computadoras WHERE Id = @Id;
END
GO

-- ============================================================
--  SPs · Venta (CU01)
-- ============================================================
IF OBJECT_ID(N'dbo.sp_Ventas_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Ventas_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Ventas_Agregar
    @DniCliente NVARCHAR(20), @IdComputadora INT,
    @FechaEntregaEstimada DATE, @UsuarioRegistro NVARCHAR(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Ventas (DniCliente, IdComputadora, FechaEntregaEstimada, Estado, UsuarioRegistro)
    VALUES (@DniCliente, @IdComputadora, @FechaEntregaEstimada, 0, @UsuarioRegistro);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS NuevoNumero;
END
GO

IF OBJECT_ID(N'dbo.sp_Ventas_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Ventas_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Ventas_ObtenerTodas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT v.NumeroVenta, v.DniCliente, v.IdComputadora, v.FechaVenta,
           v.FechaEntregaEstimada, v.Estado, v.UsuarioRegistro,
           op.NumeroOrden AS NumeroOrdenProduccion
    FROM   Ventas v
    LEFT   JOIN OrdenesProduccion op ON op.NumeroVenta = v.NumeroVenta
    ORDER  BY v.NumeroVenta DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_Ventas_ObtenerPorNumero', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Ventas_ObtenerPorNumero AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Ventas_ObtenerPorNumero
    @NumeroVenta INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT v.NumeroVenta, v.DniCliente, v.IdComputadora, v.FechaVenta,
           v.FechaEntregaEstimada, v.Estado, v.UsuarioRegistro,
           op.NumeroOrden AS NumeroOrdenProduccion
    FROM   Ventas v
    LEFT   JOIN OrdenesProduccion op ON op.NumeroVenta = v.NumeroVenta
    WHERE  v.NumeroVenta = @NumeroVenta;
END
GO

-- CU04 (escenario principal, paso 2): ventas con seña registrada y sin orden asociada.
IF OBJECT_ID(N'dbo.sp_Ventas_ObtenerParaProduccion', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Ventas_ObtenerParaProduccion AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Ventas_ObtenerParaProduccion
AS
BEGIN
    SET NOCOUNT ON;
    SELECT v.NumeroVenta, v.DniCliente, v.IdComputadora, v.FechaVenta,
           v.FechaEntregaEstimada, v.Estado, v.UsuarioRegistro,
           CAST(NULL AS INT) AS NumeroOrdenProduccion
    FROM   Ventas v
    WHERE  v.Estado = 1                                   -- Señada
      AND  EXISTS (SELECT 1 FROM Pagos p WHERE p.NumeroVenta = v.NumeroVenta AND p.Tipo = 0)
      AND  NOT EXISTS (SELECT 1 FROM OrdenesProduccion op WHERE op.NumeroVenta = v.NumeroVenta)
    ORDER  BY v.NumeroVenta DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_Ventas_CambiarEstado', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Ventas_CambiarEstado AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Ventas_CambiarEstado
    @NumeroVenta INT, @Estado INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Ventas SET Estado = @Estado WHERE NumeroVenta = @NumeroVenta;
END
GO

-- ============================================================
--  SPs · Pagos (CU03 seña / CU07 saldo final)
--  Genera el número de comprobante correlativo y lo devuelve.
-- ============================================================
IF OBJECT_ID(N'dbo.sp_Pagos_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Pagos_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Pagos_Agregar
    @NumeroVenta INT, @Tipo INT, @Monto DECIMAL(12,2),
    @FormaPago INT = 0, @Referencia NVARCHAR(100) = NULL, @Usuario NVARCHAR(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO Pagos (NumeroVenta, Tipo, Monto, FormaPago, Referencia, Usuario)
    VALUES (@NumeroVenta, @Tipo, @Monto, @FormaPago, @Referencia, @Usuario);

    DECLARE @Id INT = CAST(SCOPE_IDENTITY() AS INT);
    DECLARE @Nro NVARCHAR(30) =
        CASE WHEN @Tipo = 0 THEN N'REC-' ELSE N'FAC-' END +
        RIGHT(N'00000000' + CAST(@Id AS NVARCHAR(10)), 8);

    UPDATE Pagos SET NumeroRecibo = @Nro WHERE Id = @Id;

    SELECT Id, NumeroVenta, Tipo, NumeroRecibo, Monto, FormaPago, Referencia, Fecha, Usuario
    FROM   Pagos WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Pagos_ObtenerPorVenta', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Pagos_ObtenerPorVenta AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Pagos_ObtenerPorVenta
    @NumeroVenta INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, NumeroVenta, Tipo, NumeroRecibo, Monto, FormaPago, Referencia, Fecha, Usuario
    FROM   Pagos WHERE NumeroVenta = @NumeroVenta ORDER BY Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Pagos_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Pagos_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Pagos_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, NumeroVenta, Tipo, NumeroRecibo, Monto, FormaPago, Referencia, Fecha, Usuario
    FROM   Pagos ORDER BY Id;
END
GO

-- ============================================================
--  SPs · Orden de producción (CU04 → CU07)
-- ============================================================
IF OBJECT_ID(N'dbo.sp_OP_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_Agregar
    @NumeroVenta INT, @FechaEntregaEstimada DATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO OrdenesProduccion (NumeroVenta, FechaEntregaEstimada, Estado)
    VALUES (@NumeroVenta, @FechaEntregaEstimada, 0);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS NuevoNumero;
END
GO

IF OBJECT_ID(N'dbo.sp_OP_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_ObtenerTodas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT NumeroOrden, NumeroVenta, FechaRegistro, FechaEntregaEstimada, Estado,
           IdLinea, FechaInicioPrevista, ResponsableTecnico,
           NumeroSerie, FechaCierre,
           CcEncendido, CcConexiones, CcSistemaOperativo, CcDrivers,
           CcObservaciones, CcFecha, CcResponsable
    FROM   OrdenesProduccion ORDER BY NumeroOrden DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_OP_ObtenerPorNumero', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_ObtenerPorNumero AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_ObtenerPorNumero
    @NumeroOrden INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT NumeroOrden, NumeroVenta, FechaRegistro, FechaEntregaEstimada, Estado,
           IdLinea, FechaInicioPrevista, ResponsableTecnico,
           NumeroSerie, FechaCierre,
           CcEncendido, CcConexiones, CcSistemaOperativo, CcDrivers,
           CcObservaciones, CcFecha, CcResponsable
    FROM   OrdenesProduccion WHERE NumeroOrden = @NumeroOrden;
END
GO

-- CU07: las órdenes en un estado dado. Lo usa la pantalla "Entrega de
-- computadoras" para listar las Finalizadas (listas para retirar) y las
-- Entregadas (histórico).
IF OBJECT_ID(N'dbo.sp_OP_ObtenerPorEstado', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_ObtenerPorEstado AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_ObtenerPorEstado
    @Estado INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT NumeroOrden, NumeroVenta, FechaRegistro, FechaEntregaEstimada, Estado,
           IdLinea, FechaInicioPrevista, ResponsableTecnico,
           NumeroSerie, FechaCierre,
           CcEncendido, CcConexiones, CcSistemaOperativo, CcDrivers,
           CcObservaciones, CcFecha, CcResponsable
    FROM   OrdenesProduccion WHERE Estado = @Estado ORDER BY NumeroOrden DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_OP_ObtenerPorVenta', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_ObtenerPorVenta AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_ObtenerPorVenta
    @NumeroVenta INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT NumeroOrden, NumeroVenta, FechaRegistro, FechaEntregaEstimada, Estado,
           IdLinea, FechaInicioPrevista, ResponsableTecnico,
           NumeroSerie, FechaCierre,
           CcEncendido, CcConexiones, CcSistemaOperativo, CcDrivers,
           CcObservaciones, CcFecha, CcResponsable
    FROM   OrdenesProduccion WHERE NumeroVenta = @NumeroVenta;
END
GO

-- CU05: asigna línea, fecha de inicio y responsable → estado Planificada.
IF OBJECT_ID(N'dbo.sp_OP_Planificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_Planificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_Planificar
    @NumeroOrden INT, @IdLinea INT, @FechaInicioPrevista DATE, @ResponsableTecnico NVARCHAR(150)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE OrdenesProduccion
    SET IdLinea = @IdLinea, FechaInicioPrevista = @FechaInicioPrevista,
        ResponsableTecnico = @ResponsableTecnico, Estado = 1   -- Planificada
    WHERE NumeroOrden = @NumeroOrden;
END
GO

-- Deshace la planificación: la orden vuelve a Pendiente y se suelta la línea.
IF OBJECT_ID(N'dbo.sp_OP_Desplanificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_Desplanificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_Desplanificar
    @NumeroOrden INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE OrdenesProduccion
    SET IdLinea = NULL, FechaInicioPrevista = NULL, ResponsableTecnico = NULL, Estado = 0
    WHERE NumeroOrden = @NumeroOrden;
END
GO

IF OBJECT_ID(N'dbo.sp_OP_CambiarEstado', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_CambiarEstado AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_CambiarEstado
    @NumeroOrden INT, @Estado INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE OrdenesProduccion SET Estado = @Estado WHERE NumeroOrden = @NumeroOrden;
END
GO

-- CU06: guarda el checklist de control de calidad (aprobado o no).
IF OBJECT_ID(N'dbo.sp_OP_RegistrarControlCalidad', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_RegistrarControlCalidad AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_RegistrarControlCalidad
    @NumeroOrden INT,
    @Encendido BIT, @Conexiones BIT, @SistemaOperativo BIT, @Drivers BIT,
    @Observaciones NVARCHAR(500) = NULL, @Responsable NVARCHAR(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE OrdenesProduccion
    SET CcEncendido        = @Encendido,
        CcConexiones       = @Conexiones,
        CcSistemaOperativo = @SistemaOperativo,
        CcDrivers          = @Drivers,
        CcObservaciones    = @Observaciones,
        CcResponsable      = @Responsable,
        CcFecha            = GETDATE()
    WHERE NumeroOrden = @NumeroOrden;
END
GO

-- CU06: control aprobado → número de serie, fecha de cierre y estado Finalizada.
IF OBJECT_ID(N'dbo.sp_OP_Cerrar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OP_Cerrar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OP_Cerrar
    @NumeroOrden INT, @NumeroSerie NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE OrdenesProduccion
    SET NumeroSerie = @NumeroSerie, FechaCierre = GETDATE(), Estado = 3  -- Finalizada
    WHERE NumeroOrden = @NumeroOrden;
END
GO

PRINT 'Tablas y procedimientos de Venta y Producción (RFN1) creados/actualizados.';
GO

-- ############################################################
-- ##  26_pcfactory_compras.sql
-- ############################################################
-- ============================================================
--  26_pcfactory_compras.sql   (RFN2: COMPRA DE INSUMOS)
--
--  Reescrito tras la FUSIÓN Componente + Insumo: lo que se compra ya no es
--  un "insumo" aparte, es el mismo Componente06AV (Stock + StockMinimo).
--
--  Circuito: el sistema detecta componentes en o por debajo del mínimo →
--  el repositor arma la ORDEN DE COMPRA → pide COTIZACIÓN a un proveedor →
--  el gerente de compras la aprueba o desaprueba → al recibir la mercadería
--  se registra la FACTURA DE COMPRA y se suma el stock realmente recibido.
--
--  Claves: Id string legible (OC-2026-0001) + número de negocio correlativo.
--  Estados de OC (int):  0 Pendiente, 1 Enviada, 2 Finalizada.
--  Estados de cotización (int): 0 PorAprobar, 1 Aprobado, 2 Desaprobada.
--
--  Requiere: Componentes (21), Proveedores (23) y Usuarios (00_schema).
-- ============================================================

SET NOCOUNT ON;
GO

-- ── Limpieza del modelo viejo basado en Insumos ──────────────
-- Sólo si la base todavía tiene ese modelo (OrdenCompraDetalle sin
-- CodigoComponente). Sobre una base ya migrada no se borra nada: el modo
-- "Reparar" del instalador vuelve a correr este script.
IF OBJECT_ID('OrdenCompraDetalle','U') IS NOT NULL
   AND COL_LENGTH('OrdenCompraDetalle','CodigoComponente') IS NULL
BEGIN
    IF OBJECT_ID('FacturaCompraDetalle','U')    IS NOT NULL DROP TABLE FacturaCompraDetalle;
    IF OBJECT_ID('FacturaCompra','U')           IS NOT NULL DROP TABLE FacturaCompra;
    IF OBJECT_ID('PedidoCotizacionDetalle','U') IS NOT NULL DROP TABLE PedidoCotizacionDetalle;
    IF OBJECT_ID('PedidosCotizacion','U')       IS NOT NULL DROP TABLE PedidosCotizacion;
    IF OBJECT_ID('OrdenCompraDetalle','U')      IS NOT NULL DROP TABLE OrdenCompraDetalle;
    IF OBJECT_ID('OrdenesCompra','U')           IS NOT NULL DROP TABLE OrdenesCompra;
    IF OBJECT_ID('Seq_NumeroCompra','SO')       IS NOT NULL DROP SEQUENCE Seq_NumeroCompra;
END
GO

-- Secuencia del número de compra visible al usuario
IF OBJECT_ID('Seq_NumeroCompra','SO') IS NULL
    CREATE SEQUENCE Seq_NumeroCompra AS INT START WITH 1 INCREMENT BY 1;
GO

-- ── 6) OrdenesCompra (PK string Id + NumeroCompra correlativo) ───────────────
IF OBJECT_ID('OrdenesCompra','U') IS NULL
CREATE TABLE OrdenesCompra (
    Id           NVARCHAR(30) NOT NULL PRIMARY KEY,   -- "OC-2026-0001"
    NumeroCompra INT          NOT NULL CONSTRAINT DF_OC_Num DEFAULT (NEXT VALUE FOR Seq_NumeroCompra),
    FechaLimite  DATE         NOT NULL,
    DniRepositor NVARCHAR(20) NULL,                   -- FK Usuarios (repositor solicitante)
    Estado       INT          NOT NULL CONSTRAINT DF_OC_Estado DEFAULT (0),  -- EstadoOrdenCompra06AV
    FechaCierre  DATETIME     NULL,
    CONSTRAINT UQ_OC_Numero UNIQUE (NumeroCompra),
    CONSTRAINT FK_OC_Repositor FOREIGN KEY (DniRepositor) REFERENCES Usuarios(Dni)
);
GO

IF OBJECT_ID('OrdenCompraDetalle','U') IS NULL
CREATE TABLE OrdenCompraDetalle (
    IdOrdenCompra    NVARCHAR(30) NOT NULL,
    CodigoComponente NVARCHAR(50) NOT NULL,
    Cantidad         INT          NOT NULL,
    CONSTRAINT PK_OCD PRIMARY KEY (IdOrdenCompra, CodigoComponente),
    CONSTRAINT FK_OCD_OC   FOREIGN KEY (IdOrdenCompra)    REFERENCES OrdenesCompra(Id) ON DELETE CASCADE,
    CONSTRAINT FK_OCD_Comp FOREIGN KEY (CodigoComponente) REFERENCES Componentes(Codigo)
);
GO

-- ── 7) PedidosCotizacion (FK a OC por Id, 1..N por orden, + gerente aprobador) ─
IF OBJECT_ID('PedidosCotizacion','U') IS NULL
CREATE TABLE PedidosCotizacion (
    Numero              NVARCHAR(30)  NOT NULL PRIMARY KEY,   -- "CO-2026-0001"
    IdOrdenCompra       NVARCHAR(30)  NOT NULL,               -- FK OrdenesCompra
    IdProveedor         INT           NOT NULL,               -- FK Proveedores
    Estado              INT           NOT NULL CONSTRAINT DF_CO_Estado DEFAULT (0),  -- EstadoCotizacion06AV
    Costo               DECIMAL(18,2) NOT NULL CONSTRAINT DF_CO_Costo DEFAULT (0),
    Condiciones         NVARCHAR(500) NULL,
    FechaEmision        DATETIME      NOT NULL CONSTRAINT DF_CO_Fecha DEFAULT (GETDATE()),
    DniGerenteAprobador NVARCHAR(20)  NULL,                   -- FK Usuarios (null hasta aprobar/desaprobar)
    CONSTRAINT FK_CO_OC        FOREIGN KEY (IdOrdenCompra)       REFERENCES OrdenesCompra(Id),
    CONSTRAINT FK_CO_Proveedor FOREIGN KEY (IdProveedor)        REFERENCES Proveedores(Id),
    CONSTRAINT FK_CO_Gerente   FOREIGN KEY (DniGerenteAprobador) REFERENCES Usuarios(Dni)
);
GO

-- ── 8) FacturaCompra (recepción de mercadería) + detalle ─────────────────────
IF OBJECT_ID('FacturaCompra','U') IS NULL
CREATE TABLE FacturaCompra (
    NumeroFactura NVARCHAR(30)  NOT NULL PRIMARY KEY,   -- "FC-2026-0001"
    IdOrdenCompra NVARCHAR(30)  NOT NULL,               -- FK OrdenesCompra
    FechaEmision  DATETIME      NOT NULL,
    FechaEntrega  DATETIME      NOT NULL,
    Total         DECIMAL(18,2) NOT NULL CONSTRAINT DF_FC_Total DEFAULT (0),
    Observaciones NVARCHAR(1000) NULL,                  -- diferencias pedido vs recibido
    CONSTRAINT FK_FC_OC FOREIGN KEY (IdOrdenCompra) REFERENCES OrdenesCompra(Id)
);
GO

IF OBJECT_ID('FacturaCompraDetalle','U') IS NULL
CREATE TABLE FacturaCompraDetalle (
    NumeroFactura    NVARCHAR(30) NOT NULL,
    CodigoComponente NVARCHAR(50) NOT NULL,
    Cantidad         INT          NOT NULL,             -- cantidad REAL recibida
    CONSTRAINT PK_FCD PRIMARY KEY (NumeroFactura, CodigoComponente),
    CONSTRAINT FK_FCD_FC   FOREIGN KEY (NumeroFactura)    REFERENCES FacturaCompra(NumeroFactura) ON DELETE CASCADE,
    CONSTRAINT FK_FCD_Comp FOREIGN KEY (CodigoComponente) REFERENCES Componentes(Codigo)
);
GO

-- ============================================================
--  SPs · Compras
-- ============================================================
IF OBJECT_ID(N'dbo.sp_OrdenesCompra_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_Agregar
    @Id NVARCHAR(30), @FechaLimite DATE, @DniRepositor NVARCHAR(20), @NumeroCompra INT OUTPUT AS
BEGIN SET NOCOUNT ON;
    INSERT INTO OrdenesCompra (Id, FechaLimite, DniRepositor, Estado)
    VALUES (@Id, @FechaLimite, @DniRepositor, 0);
    SELECT @NumeroCompra = NumeroCompra FROM OrdenesCompra WHERE Id=@Id;
END
GO

IF OBJECT_ID(N'dbo.sp_OrdenCompra_AgregarDetalle', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenCompra_AgregarDetalle AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenCompra_AgregarDetalle
    @IdOrdenCompra NVARCHAR(30), @CodigoComponente NVARCHAR(50), @Cantidad INT AS
BEGIN SET NOCOUNT ON;
    INSERT INTO OrdenCompraDetalle (IdOrdenCompra, CodigoComponente, Cantidad)
    VALUES (@IdOrdenCompra, @CodigoComponente, @Cantidad);
END
GO

IF OBJECT_ID(N'dbo.sp_OrdenesCompra_CambiarEstado', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_CambiarEstado AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_CambiarEstado @Id NVARCHAR(30), @Estado INT AS
BEGIN SET NOCOUNT ON; UPDATE OrdenesCompra SET Estado=@Estado WHERE Id=@Id; END
GO

IF OBJECT_ID(N'dbo.sp_OrdenesCompra_Cerrar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_Cerrar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_Cerrar @Id NVARCHAR(30), @FechaCierre DATETIME AS
BEGIN SET NOCOUNT ON;
    UPDATE OrdenesCompra SET Estado=2 /*Finalizada*/, FechaCierre=@FechaCierre WHERE Id=@Id;
END
GO

IF OBJECT_ID(N'dbo.sp_OrdenesCompra_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_ObtenerTodas AS
BEGIN SET NOCOUNT ON;
    SELECT Id, NumeroCompra, FechaLimite, DniRepositor, Estado, FechaCierre
    FROM OrdenesCompra ORDER BY NumeroCompra DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_OrdenCompra_ObtenerDetalle', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenCompra_ObtenerDetalle AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenCompra_ObtenerDetalle @IdOrdenCompra NVARCHAR(30) AS
BEGIN SET NOCOUNT ON;
    SELECT d.CodigoComponente, d.Cantidad, c.Descripcion, c.Marca, c.Modelo, c.PrecioUnitario,
           c.Stock, c.StockMinimo, c.Tipo
    FROM OrdenCompraDetalle d JOIN Componentes c ON c.Codigo=d.CodigoComponente
    WHERE d.IdOrdenCompra=@IdOrdenCompra;
END
GO

IF OBJECT_ID(N'dbo.sp_Cotizacion_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Cotizacion_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Cotizacion_Agregar
    @Numero NVARCHAR(30), @IdOrdenCompra NVARCHAR(30), @IdProveedor INT,
    @Costo DECIMAL(18,2), @Condiciones NVARCHAR(500) AS
BEGIN SET NOCOUNT ON;
    INSERT INTO PedidosCotizacion (Numero, IdOrdenCompra, IdProveedor, Estado, Costo, Condiciones)
    VALUES (@Numero, @IdOrdenCompra, @IdProveedor, 0 /*PorAprobar*/, @Costo, @Condiciones);
END
GO

IF OBJECT_ID(N'dbo.sp_Cotizacion_CambiarEstado', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Cotizacion_CambiarEstado AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Cotizacion_CambiarEstado
    @Numero NVARCHAR(30), @Estado INT, @DniGerenteAprobador NVARCHAR(20) AS
BEGIN SET NOCOUNT ON;
    UPDATE PedidosCotizacion SET Estado=@Estado, DniGerenteAprobador=@DniGerenteAprobador WHERE Numero=@Numero;
END
GO

IF OBJECT_ID(N'dbo.sp_Cotizacion_ObtenerPorOrden', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Cotizacion_ObtenerPorOrden AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Cotizacion_ObtenerPorOrden @IdOrdenCompra NVARCHAR(30) AS
BEGIN SET NOCOUNT ON;
    SELECT Numero, IdOrdenCompra, IdProveedor, Estado, Costo, Condiciones, FechaEmision, DniGerenteAprobador
    FROM PedidosCotizacion WHERE IdOrdenCompra=@IdOrdenCompra ORDER BY FechaEmision DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_Cotizacion_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Cotizacion_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Cotizacion_ObtenerTodas AS
BEGIN SET NOCOUNT ON;
    SELECT Numero, IdOrdenCompra, IdProveedor, Estado, Costo, Condiciones, FechaEmision, DniGerenteAprobador
    FROM PedidosCotizacion ORDER BY FechaEmision DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_FacturaCompra_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_FacturaCompra_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_FacturaCompra_Agregar
    @NumeroFactura NVARCHAR(30), @IdOrdenCompra NVARCHAR(30), @FechaEmision DATETIME,
    @FechaEntrega DATETIME, @Total DECIMAL(18,2), @Observaciones NVARCHAR(1000) AS
BEGIN SET NOCOUNT ON;
    INSERT INTO FacturaCompra (NumeroFactura, IdOrdenCompra, FechaEmision, FechaEntrega, Total, Observaciones)
    VALUES (@NumeroFactura, @IdOrdenCompra, @FechaEmision, @FechaEntrega, @Total, @Observaciones);
END
GO

IF OBJECT_ID(N'dbo.sp_FacturaCompra_AgregarDetalle', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_FacturaCompra_AgregarDetalle AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_FacturaCompra_AgregarDetalle
    @NumeroFactura NVARCHAR(30), @CodigoComponente NVARCHAR(50), @Cantidad INT AS
BEGIN SET NOCOUNT ON;
    INSERT INTO FacturaCompraDetalle (NumeroFactura, CodigoComponente, Cantidad)
    VALUES (@NumeroFactura, @CodigoComponente, @Cantidad);
END
GO

PRINT 'Tablas y procedimientos de Compras (RFN2) creados/actualizados.';
GO

-- ############################################################
-- ##  27_pcfactory_patentes.sql
-- ############################################################
-- ============================================================
--  27_pcfactory_patentes.sql
--  Patentes de acceso a las pantallas del dominio PC Factory.
--
--  Cada patente habilita la visibilidad de un módulo del sidebar
--  (ver ConfigurarModulosPcFactory / AgregarModuloPcFactory en
--   FRMMain.cs). Sin la patente, el módulo NO se agrega al menú.
--
--  Los Ids deben coincidir EXACTAMENTE con los valores del enum
--  PatenteEnum06AV (SER/Enums/PatenteEnum06AV.cs).
--
--  Se asignan directamente al rol Administrador (RolPatentes), igual
--  que GestionarRoles / GestionarFamilias.
-- ============================================================

BEGIN TRANSACTION;
BEGIN TRY

    -- ── PATENTES ─────────────────────────────────────────────
    DECLARE @Patentes TABLE (Id NVARCHAR(450), Descripcion NVARCHAR(200));
    INSERT INTO @Patentes (Id, Descripcion) VALUES
        ('GestionarClientes',          'Gestionar clientes'),
        ('GestionarComponentes',       'Gestionar componentes'),
        ('GestionarInsumos',           'Gestionar insumos'),
        ('GestionarProveedores',       'Gestionar proveedores'),
        ('GestionarLineasEnsamblaje',  'Gestionar líneas de ensamblaje'),
        ('GestionarVentas',            'Gestionar ventas'),
        ('GestionarEntregas',          'Entregar computadoras'),
        ('GestionarProduccion',        'Gestionar producción'),
        ('GestionarCompras',           'Gestionar compras'),
        ('GestionarModelosEstandar',   'Gestionar modelos estándar');

    INSERT INTO Patentes (Id, Descripcion)
    SELECT p.Id, p.Descripcion
    FROM   @Patentes p
    WHERE  NOT EXISTS (SELECT 1 FROM Patentes x WHERE x.Id = p.Id);

    -- ── ROL ADMINISTRADOR → PATENTES DIRECTAS ────────────────
    DECLARE @IdRolAdmin NVARCHAR(450);

    SELECT @IdRolAdmin = Id
    FROM   Roles
    WHERE  Descripcion = 'Administrador' OR Codigo = 'ADM';

    IF @IdRolAdmin IS NULL
        RAISERROR('No se encontró el rol Administrador (por Descripcion o Codigo=ADM).', 16, 1);

    INSERT INTO RolPatentes (IdRol, IdPatente)
    SELECT @IdRolAdmin, p.Id
    FROM   @Patentes p
    WHERE  NOT EXISTS (SELECT 1 FROM RolPatentes rp
                       WHERE rp.IdRol = @IdRolAdmin AND rp.IdPatente = p.Id);

    COMMIT TRANSACTION;
    PRINT 'Seed de patentes PC Factory completado (asignadas al rol Administrador).';

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    PRINT 'Error en el seed de patentes PC Factory: ' + ERROR_MESSAGE();
END CATCH
GO

-- ############################################################
-- ##  28_pcfactory_modelos.sql
-- ############################################################
-- ============================================================
--  28_pcfactory_modelos.sql
--  Catálogo de modelos de computadora ESTÁNDAR (RFN1). Cada modelo
--  tiene un nombre y una lista de componentes predefinidos. Al armar
--  una orden "Estándar" se elige un modelo y se cargan sus componentes.
-- ============================================================

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'ModelosEstandar')
CREATE TABLE ModelosEstandar (
    Id          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Nombre      NVARCHAR(150) NOT NULL,
    Descripcion NVARCHAR(300) NULL
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'ModeloEstandarComponentes')
CREATE TABLE ModeloEstandarComponentes (
    IdModelo         INT          NOT NULL,
    CodigoComponente NVARCHAR(50) NOT NULL,
    CONSTRAINT PK_ModeloComp PRIMARY KEY (IdModelo, CodigoComponente),
    CONSTRAINT FK_ModeloComp_Modelo FOREIGN KEY (IdModelo)
        REFERENCES ModelosEstandar(Id),
    CONSTRAINT FK_ModeloComp_Comp FOREIGN KEY (CodigoComponente)
        REFERENCES Componentes(Codigo)
);
GO

IF OBJECT_ID(N'dbo.sp_ModeloEstandar_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ModeloEstandar_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ModeloEstandar_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Descripcion FROM ModelosEstandar ORDER BY Nombre;
END
GO

IF OBJECT_ID(N'dbo.sp_ModeloEstandar_ObtenerComponentes', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ModeloEstandar_ObtenerComponentes AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ModeloEstandar_ObtenerComponentes
    @IdModelo INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CodigoComponente FROM ModeloEstandarComponentes WHERE IdModelo = @IdModelo;
END
GO

IF OBJECT_ID(N'dbo.sp_ModeloEstandar_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ModeloEstandar_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ModeloEstandar_Agregar
    @Nombre NVARCHAR(150), @Descripcion NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO ModelosEstandar (Nombre, Descripcion) VALUES (@Nombre, @Descripcion);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS NuevoId;
END
GO

IF OBJECT_ID(N'dbo.sp_ModeloEstandar_Modificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ModeloEstandar_Modificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ModeloEstandar_Modificar
    @Id INT, @Nombre NVARCHAR(150), @Descripcion NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE ModelosEstandar SET Nombre = @Nombre, Descripcion = @Descripcion WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_ModeloEstandar_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ModeloEstandar_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ModeloEstandar_Eliminar
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM ModeloEstandarComponentes WHERE IdModelo = @Id;
    DELETE FROM ModelosEstandar WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_ModeloEstandar_AgregarComponente', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ModeloEstandar_AgregarComponente AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ModeloEstandar_AgregarComponente
    @IdModelo INT, @CodigoComponente NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM ModeloEstandarComponentes
                   WHERE IdModelo = @IdModelo AND CodigoComponente = @CodigoComponente)
        INSERT INTO ModeloEstandarComponentes (IdModelo, CodigoComponente)
        VALUES (@IdModelo, @CodigoComponente);
END
GO

IF OBJECT_ID(N'dbo.sp_ModeloEstandar_QuitarComponentes', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ModeloEstandar_QuitarComponentes AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ModeloEstandar_QuitarComponentes
    @IdModelo INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM ModeloEstandarComponentes WHERE IdModelo = @IdModelo;
END
GO

-- Patente de acceso al ABM de modelos estándar (coincide con PatenteEnum06AV).
IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'GestionarModelosEstandar')
    INSERT INTO Patentes (Id, Descripcion) VALUES ('GestionarModelosEstandar', 'Gestionar modelos estándar');
GO

DECLARE @IdRolAdmin NVARCHAR(450);
SELECT @IdRolAdmin = Id FROM Roles WHERE Descripcion = 'Administrador' OR Codigo = 'ADM';
IF @IdRolAdmin IS NOT NULL AND NOT EXISTS
    (SELECT 1 FROM RolPatentes WHERE IdRol = @IdRolAdmin AND IdPatente = 'GestionarModelosEstandar')
    INSERT INTO RolPatentes (IdRol, IdPatente) VALUES (@IdRolAdmin, 'GestionarModelosEstandar');
GO

PRINT 'Catálogo de modelos estándar (RFN1) creado/actualizado.';
GO

-- ############################################################
-- ##  29_pcfactory_bitacora_componentes.sql
-- ############################################################
-- ============================================================
--  29_pcfactory_bitacora_componentes.sql
--  BITÁCORA DE CAMBIOS de Componentes (histórico por TRIGGERS).
--
--  Toda la auditoría vive en la base: la aplicación solo hace INSERT/UPDATE
--  sobre Componentes a través de los SP de 21_pcfactory_componentes.sql y
--  NUNCA escribe en Componentes_C.
--
--  · Componentes_C guarda, por componente, como máximo DOS filas: la versión
--    VIGENTE (Act = 1) y la ANTERIOR (Act = 0). Hay a lo sumo una vigente por
--    código (índice único filtrado UX_ComponentesC_UnicoActivo).
--  · TR_Componentes_Insert         → alta: primera versión, Act = 1.
--  · TR_Componentes_Update         → modificación o baja lógica: borra la
--    anterior previa, la vigente pasa a anterior (Act = 0) y se agrega la
--    nueva (Act = 1). El orden DELETE → UPDATE → INSERT es obligatorio: al
--    revés el índice único se rompe.
--  · TR_Componentes_BloquearDelete → prohíbe el borrado físico.
--
--  RUIDO DE STOCK: reservar / liberar reserva NO genera versión nueva
--  (solo tocan StockReservado, que no se audita). Sí la generan los cambios
--  de Stock, precio, descripción, tipo, marca, modelo, mínimo y baja lógica.
--
--  Requiere que 21_pcfactory_componentes.sql se haya ejecutado antes.
-- ============================================================

SET NOCOUNT ON;
GO

-- ── Tabla histórica ──────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Componentes_C')
CREATE TABLE Componentes_C (
    IdHistorico      INT IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_Componentes_C PRIMARY KEY,
    CodigoComponente NVARCHAR(50)   NOT NULL,
    Fecha            DATE           NOT NULL,
    Hora             TIME(0)        NOT NULL,
    Descripcion      NVARCHAR(200)  NOT NULL,
    Tipo             INT            NOT NULL,
    Marca            NVARCHAR(100)  NULL,
    Modelo           NVARCHAR(100)  NULL,
    PrecioUnitario   DECIMAL(12,2)  NOT NULL,
    Stock            INT            NOT NULL,
    StockMinimo      INT            NOT NULL,
    Bit_Lo_Bo        BIT            NOT NULL CONSTRAINT DF_CompC_BitLoBo DEFAULT (0),
    Act              BIT            NOT NULL CONSTRAINT DF_CompC_Act     DEFAULT (0),
    CONSTRAINT FK_Componentes_C_Componentes
        FOREIGN KEY (CodigoComponente) REFERENCES Componentes(Codigo)
);
GO

-- Un único registro vigente por componente.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_ComponentesC_UnicoActivo')
    CREATE UNIQUE INDEX UX_ComponentesC_UnicoActivo
        ON Componentes_C (CodigoComponente)
        WHERE Act = 1;
GO

-- Búsquedas de la pantalla de bitácora (filtro por código y rango de fechas).
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_ComponentesC_CodigoFecha')
    CREATE INDEX IX_ComponentesC_CodigoFecha
        ON Componentes_C (CodigoComponente, Fecha, Hora);
GO

-- ── Trigger de ALTA ──────────────────────────────────────────
CREATE OR ALTER TRIGGER TR_Componentes_Insert
ON Componentes
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO Componentes_C (CodigoComponente, Fecha, Hora, Descripcion, Tipo,
                               Marca, Modelo, PrecioUnitario, Stock, StockMinimo,
                               Bit_Lo_Bo, Act)
    SELECT i.Codigo,
           CAST(GETDATE() AS DATE),
           CAST(GETDATE() AS TIME(0)),
           i.Descripcion, i.Tipo, i.Marca, i.Modelo, i.PrecioUnitario,
           i.Stock, i.StockMinimo, i.Bit_Lo_Bo, 1
    FROM   INSERTED i;
END
GO

-- ── Trigger de MODIFICACIÓN / BAJA LÓGICA ────────────────────
CREATE OR ALTER TRIGGER TR_Componentes_Update
ON Componentes
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Evita versionar dos veces si el UPDATE viene disparado por otro trigger.
    IF TRIGGER_NESTLEVEL() > 1 RETURN;

    -- Movimientos que solo tocan StockReservado (reserva de venta, liberación)
    -- no son un cambio del componente: no generan versión.
    IF  NOT UPDATE(Descripcion)    AND NOT UPDATE(Tipo)  AND NOT UPDATE(Marca)
    AND NOT UPDATE(Modelo)         AND NOT UPDATE(Stock) AND NOT UPDATE(StockMinimo)
    AND NOT UPDATE(PrecioUnitario) AND NOT UPDATE(Bit_Lo_Bo)
        RETURN;

    -- Solo las filas cuyo contenido auditado cambió realmente.
    DECLARE @Cambiados TABLE (Codigo NVARCHAR(50) NOT NULL PRIMARY KEY);

    INSERT INTO @Cambiados (Codigo)
    SELECT i.Codigo
    FROM   INSERTED i
    INNER JOIN DELETED d ON d.Codigo = i.Codigo
    WHERE  ISNULL(i.Descripcion, N'') <> ISNULL(d.Descripcion, N'')
        OR i.Tipo                     <> d.Tipo
        OR ISNULL(i.Marca,  N'')      <> ISNULL(d.Marca,  N'')
        OR ISNULL(i.Modelo, N'')      <> ISNULL(d.Modelo, N'')
        OR i.PrecioUnitario           <> d.PrecioUnitario
        OR i.Stock                    <> d.Stock
        OR i.StockMinimo              <> d.StockMinimo
        OR i.Bit_Lo_Bo                <> d.Bit_Lo_Bo;

    IF NOT EXISTS (SELECT 1 FROM @Cambiados) RETURN;

    -- 0) Solo se guarda UNA versión anterior: se descarta la anterior previa.
    DELETE C
    FROM   Componentes_C C
    INNER JOIN @Cambiados X ON X.Codigo = C.CodigoComponente
    WHERE  C.Act = 0;

    -- 1) Se apaga la versión vigente (pasa a ser la anterior)...
    UPDATE C
    SET    C.Act = 0
    FROM   Componentes_C C
    INNER JOIN @Cambiados X ON X.Codigo = C.CodigoComponente
    WHERE  C.Act = 1;

    -- 2) ...y recién ahí se inserta la nueva. Invertir el orden viola
    --     el índice único de "un solo vigente por componente".
    INSERT INTO Componentes_C (CodigoComponente, Fecha, Hora, Descripcion, Tipo,
                               Marca, Modelo, PrecioUnitario, Stock, StockMinimo,
                               Bit_Lo_Bo, Act)
    SELECT i.Codigo,
           CAST(GETDATE() AS DATE),
           CAST(GETDATE() AS TIME(0)),
           i.Descripcion, i.Tipo, i.Marca, i.Modelo, i.PrecioUnitario,
           i.Stock, i.StockMinimo, i.Bit_Lo_Bo, 1
    FROM   INSERTED i
    INNER JOIN @Cambiados X ON X.Codigo = i.Codigo;
END
GO

-- ── Trigger que BLOQUEA EL BORRADO FÍSICO ────────────────────
CREATE OR ALTER TRIGGER TR_Componentes_BloquearDelete
ON Componentes
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

    THROW 51010, 'No se permite el borrado físico de componentes. Usá la baja lógica (Bit_Lo_Bo = 1).', 1;
END
GO

-- ── Bitácora: consulta con filtros ───────────────────────────
IF OBJECT_ID(N'dbo.sp_ComponentesC_Listar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ComponentesC_Listar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ComponentesC_Listar
    @Codigo      NVARCHAR(50)  = NULL,
    @Descripcion NVARCHAR(200) = NULL,
    @FechaIni    DATE          = NULL,
    @FechaFin    DATE          = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT C.IdHistorico, C.CodigoComponente, C.Fecha, C.Hora, C.Descripcion,
           C.Tipo, C.Marca, C.Modelo, C.PrecioUnitario, C.Stock, C.StockMinimo,
           C.Bit_Lo_Bo, C.Act
    FROM   Componentes_C C
    WHERE  (@Codigo      IS NULL OR C.CodigoComponente LIKE '%' + @Codigo + '%')
      AND  (@Descripcion IS NULL OR C.Descripcion      LIKE '%' + @Descripcion + '%')
      AND  (@FechaIni    IS NULL OR C.Fecha >= @FechaIni)
      AND  (@FechaFin    IS NULL OR C.Fecha <= @FechaFin)
    ORDER BY C.CodigoComponente, C.Fecha DESC, C.Hora DESC, C.IdHistorico DESC;
END
GO

-- ── Bitácora: restaurar una versión histórica ────────────────
--  Escribe sobre Componentes (nunca sobre Componentes_C): el trigger de
--  UPDATE hace el intercambio. La versión restaurada pasa a ser la vigente y
--  la que estaba vigente queda como anterior (se puede volver a activar).
IF OBJECT_ID(N'dbo.sp_ComponentesC_Activar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ComponentesC_Activar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ComponentesC_Activar
    @IdHistorico INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Codigo      NVARCHAR(50),  @Descripcion NVARCHAR(200),
            @Tipo        INT,           @Marca       NVARCHAR(100),
            @Modelo      NVARCHAR(100), @Precio      DECIMAL(12,2),
            @Stock       INT,           @StockMinimo INT,
            @BitLoBo     BIT,           @Act         BIT;

    SELECT @Codigo = CodigoComponente, @Descripcion = Descripcion, @Tipo = Tipo,
           @Marca = Marca, @Modelo = Modelo, @Precio = PrecioUnitario,
           @Stock = Stock, @StockMinimo = StockMinimo, @BitLoBo = Bit_Lo_Bo,
           @Act = Act
    FROM   Componentes_C
    WHERE  IdHistorico = @IdHistorico;

    IF @Codigo IS NULL
        THROW 51011, 'No existe el registro histórico indicado.', 1;

    IF @Act = 1
        THROW 51012, 'Esa versión ya es la vigente del componente.', 1;

    IF NOT EXISTS (SELECT 1 FROM Componentes WHERE Codigo = @Codigo)
        THROW 51013, 'El componente de esa versión histórica ya no existe.', 1;

    UPDATE Componentes
    SET    Descripcion    = @Descripcion,
           Tipo           = @Tipo,
           Marca          = @Marca,
           Modelo         = @Modelo,
           PrecioUnitario = @Precio,
           Stock          = @Stock,
           StockMinimo    = @StockMinimo,
           Bit_Lo_Bo      = @BitLoBo
    WHERE  Codigo = @Codigo;
END
GO

-- ── Línea base: una versión vigente por componente ya existente ──
--  Para bases que ya tenían componentes cargados antes de esta bitácora.
INSERT INTO Componentes_C (CodigoComponente, Fecha, Hora, Descripcion, Tipo,
                           Marca, Modelo, PrecioUnitario, Stock, StockMinimo,
                           Bit_Lo_Bo, Act)
SELECT c.Codigo,
       CAST(GETDATE() AS DATE),
       CAST(GETDATE() AS TIME(0)),
       c.Descripcion, c.Tipo, c.Marca, c.Modelo, c.PrecioUnitario,
       c.Stock, c.StockMinimo, c.Bit_Lo_Bo, 1
FROM   Componentes c
WHERE  NOT EXISTS (SELECT 1 FROM Componentes_C h
                   WHERE h.CodigoComponente = c.Codigo AND h.Act = 1);
GO

-- ── Depuración: deja solo la versión anterior más reciente ──
--  Bases creadas con el trigger viejo guardaban todas las versiones.
;WITH Anteriores AS (
    SELECT IdHistorico,
           ROW_NUMBER() OVER (PARTITION BY CodigoComponente
                              ORDER BY Fecha DESC, Hora DESC, IdHistorico DESC) AS n
    FROM   Componentes_C
    WHERE  Act = 0
)
DELETE FROM Anteriores WHERE n > 1;
GO

PRINT 'Bitácora de cambios de Componentes (Componentes_C + triggers) creada/actualizada.';
GO

-- ############################################################
-- ##  30_seed_demo_pcfactory.sql
-- ############################################################
-- ============================================================
--  30_seed_demo_pcfactory.sql
--  Carga de DATOS MAESTROS iniciales de PC Factory (pocos, de ejemplo):
--  Componentes (3 bajo el stock mínimo para poder probar Compras),
--  Proveedores, Líneas de ensamblaje, Clientes y Modelos estándar
--  (con sus componentes). NO carga ventas ni compras: se registran
--  desde el sistema recorriendo PN1 y PN2.
--
--  Requisitos: correr antes 99_pcfactory_all.sql (crea las tablas).
--  Es idempotente: usa "WHERE NOT EXISTS", se puede correr varias veces.
--
--  Referencia de Tipo de componente (enum BE.TipoComponente06AV):
--    0=Procesador 1=MemoriaRAM 2=Disco 3=PlacaMadre 4=Fuente
--    5=Gabinete 6=PlacaDeVideo 7=Refrigeracion 8=Otro
-- ============================================================

SET NOCOUNT ON;
PRINT '>>> Cargando datos de demostración de PC Factory...';

-- ── 1) COMPONENTES ───────────────────────────────────────────
INSERT INTO Componentes (Codigo, Descripcion, Tipo, Marca, Modelo, PrecioUnitario, Stock, StockMinimo)
SELECT v.Codigo, v.Descripcion, v.Tipo, v.Marca, v.Modelo, v.PrecioUnitario, v.Stock, v.StockMinimo
FROM (VALUES
    (N'CPU-001', N'Procesador 6 núcleos',      0, N'Intel',   N'Core i5-12400',   180.00, 25,  5),
    (N'CPU-002', N'Procesador 6 núcleos',      0, N'AMD',     N'Ryzen 5 5600',    160.00, 20,  5),
    (N'RAM-001', N'Memoria RAM 16GB DDR4',     1, N'Kingston',N'Fury 3200',        55.00, 40, 10),
    (N'RAM-002', N'Memoria RAM 32GB DDR4',     1, N'Corsair', N'Vengeance 3600',  105.00, 15,  5),
    (N'SSD-001', N'Disco SSD 1TB NVMe',        2, N'Samsung', N'980 Pro',          80.00, 30,  8),
    (N'HDD-001', N'Disco HDD 2TB',             2, N'Seagate', N'Barracuda',        60.00, 18,  6),
    (N'MB-001',  N'Placa madre B660',          3, N'ASUS',    N'Prime B660',      130.00, 20,  5),
    (N'MB-002',  N'Placa madre B550',          3, N'Gigabyte',N'B550 Aorus',      120.00, 16,  5),
    (N'PSU-001', N'Fuente 650W 80+ Bronze',    4, N'EVGA',    N'650 BR',           70.00, 22,  6),
    (N'GAB-001', N'Gabinete ATX con vidrio',   5, N'NZXT',    N'H510',             65.00, 25,  6),
    (N'GPU-001', N'Placa de video RTX 3060',   6, N'MSI',     N'Ventus 3060',     330.00, 10,  3),
    (N'COOL-001',N'Cooler para CPU',           7, N'CoolerMaster', N'Hyper 212',   35.00, 30,  8)
) v(Codigo, Descripcion, Tipo, Marca, Modelo, PrecioUnitario, Stock, StockMinimo)
WHERE NOT EXISTS (SELECT 1 FROM Componentes c WHERE c.Codigo = v.Codigo);
PRINT '   Componentes cargados.';

-- ── 2) COMPONENTES BAJO MÍNIMO (RFN2) ───────────────────────
--  Insumos se fusionó en Componentes: para tener faltantes con que probar
--  Compras, se bajan tres componentes por debajo de su stock mínimo.
UPDATE Componentes SET Stock = 2, StockMinimo = 10 WHERE Codigo = N'COOL-001';
UPDATE Componentes SET Stock = 3, StockMinimo = 12 WHERE Codigo = N'HDD-001';
UPDATE Componentes SET Stock = 4, StockMinimo = 15 WHERE Codigo = N'PSU-001';
PRINT '   3 componentes quedan bajo stock para probar Compras.';

-- ── 3) PROVEEDORES ───────────────────────────────────────────
INSERT INTO Proveedores (Nombre, Cuit, Email, Telefono, Direccion)
SELECT v.Nombre, v.Cuit, v.Email, v.Telefono, v.Direccion
FROM (VALUES
    (N'Insumos del Sur SRL', N'30-11111111-1', N'ventas@insumosdelsur.com', N'011-4001-1000', N'Av. Mitre 1234, Avellaneda'),
    (N'TecnoParts SA',       N'30-22222222-2', N'compras@tecnoparts.com',   N'011-4002-2000', N'Calle Falsa 456, CABA'),
    (N'Distribuidora Norte', N'30-33333333-3', N'info@distnorte.com',       N'0351-500-3000', N'Bv. San Juan 789, Córdoba'),
    (N'ComponentesYA',       N'30-44444444-4', N'hola@componentesya.com',   N'0341-600-4000', N'Pellegrini 321, Rosario')
) v(Nombre, Cuit, Email, Telefono, Direccion)
WHERE NOT EXISTS (SELECT 1 FROM Proveedores p WHERE p.Cuit = v.Cuit);
PRINT '   Proveedores cargados.';

-- ── 4) LÍNEAS DE ENSAMBLAJE ──────────────────────────────────
INSERT INTO LineasEnsamblaje (Nombre, Descripcion, Disponible)
SELECT v.Nombre, v.Descripcion, v.Disponible
FROM (VALUES
    (N'Línea A', N'Armado general',      CONVERT(BIT,1)),
    (N'Línea B', N'Equipos gamer',       CONVERT(BIT,1)),
    (N'Línea C', N'Equipos de oficina',  CONVERT(BIT,1))
) v(Nombre, Descripcion, Disponible)
WHERE NOT EXISTS (SELECT 1 FROM LineasEnsamblaje l WHERE l.Nombre = v.Nombre);
PRINT '   Líneas de ensamblaje cargadas.';

-- ── 5) CLIENTES ──────────────────────────────────────────────
INSERT INTO Clientes (Dni, Nombre, Apellido, Telefono, Direccion)
SELECT v.Dni, v.Nombre, v.Apellido, v.Telefono, v.Direccion
FROM (VALUES
    (N'30111222', N'Juan',   N'Pérez',     N'11-5001-0001', N'San Martín 100, CABA'),
    (N'28999888', N'María',  N'Gómez',     N'11-5001-0002', N'Belgrano 200, CABA'),
    (N'33444555', N'Carlos', N'López',     N'351-500-0003', N'Colón 300, Córdoba'),
    (N'27888999', N'Ana',    N'Torres',    N'341-600-0004', N'Córdoba 400, Rosario'),
    (N'31222333', N'Lucía',  N'Fernández', N'11-5001-0005', N'Rivadavia 500, CABA')
) v(Dni, Nombre, Apellido, Telefono, Direccion)
WHERE NOT EXISTS (SELECT 1 FROM Clientes c WHERE c.Dni = v.Dni);
PRINT '   Clientes cargados.';

-- ── 6) MODELOS ESTÁNDAR ──────────────────────────────────────
INSERT INTO ModelosEstandar (Nombre, Descripcion)
SELECT v.Nombre, v.Descripcion
FROM (VALUES
    (N'PC Oficina', N'Equipo para tareas de oficina y navegación'),
    (N'PC Gamer',   N'Equipo de alto rendimiento con placa de video dedicada'),
    (N'PC Básica',  N'Equipo económico para uso general')
) v(Nombre, Descripcion)
WHERE NOT EXISTS (SELECT 1 FROM ModelosEstandar m WHERE m.Nombre = v.Nombre);
PRINT '   Modelos estándar cargados.';

-- Componentes de cada modelo (resuelve el Id del modelo por Nombre).
INSERT INTO ModeloEstandarComponentes (IdModelo, CodigoComponente)
SELECT m.Id, v.Codigo
FROM (VALUES
    -- PC Oficina
    (N'PC Oficina', N'CPU-001'), (N'PC Oficina', N'RAM-001'), (N'PC Oficina', N'SSD-001'),
    (N'PC Oficina', N'MB-002'),  (N'PC Oficina', N'PSU-001'), (N'PC Oficina', N'GAB-001'),
    -- PC Gamer
    (N'PC Gamer', N'CPU-002'), (N'PC Gamer', N'RAM-002'), (N'PC Gamer', N'SSD-001'),
    (N'PC Gamer', N'MB-001'),  (N'PC Gamer', N'PSU-001'), (N'PC Gamer', N'GAB-001'),
    (N'PC Gamer', N'GPU-001'), (N'PC Gamer', N'COOL-001'),
    -- PC Básica
    (N'PC Básica', N'CPU-001'), (N'PC Básica', N'RAM-001'), (N'PC Básica', N'HDD-001'),
    (N'PC Básica', N'MB-002'),  (N'PC Básica', N'PSU-001'), (N'PC Básica', N'GAB-001')
) v(Modelo, Codigo)
JOIN ModelosEstandar m ON m.Nombre = v.Modelo
WHERE EXISTS (SELECT 1 FROM Componentes c WHERE c.Codigo = v.Codigo)
  AND NOT EXISTS (SELECT 1 FROM ModeloEstandarComponentes mc
                  WHERE mc.IdModelo = m.Id AND mc.CodigoComponente = v.Codigo);
PRINT '   Componentes de modelos estándar asociados.';

-- ── 7) SIN VENTAS NI COMPRAS ────────────────────────────────
--  El sistema se instala solo con datos maestros: no se cargan ventas, pagos,
--  órdenes de producción ni compras. Esos movimientos se registran desde el
--  sistema (PN1 y PN2).

-- ── Recalcular el Dígito Verificador tras la carga masiva ────
-- (opcional: la app lo recalcula sola; esto lo deja consistente ya mismo)
IF OBJECT_ID('DV') IS NOT NULL
    PRINT '   (El Dígito Verificador se recalculará al operar desde la app.)';

PRINT '>>> Datos de demostración cargados correctamente.';
GO

-- ############################################################
-- ##  31_pcfactory_patentes_compras.sql
-- ############################################################
-- ============================================================
--  31_pcfactory_patentes_compras.sql
--  Patentes de ACCIÓN del circuito de compras (RFN2).
--
--  Reemplazan la validación por nombre de rol que hacía
--  BLL/RolNegocio06AV.cs (eliminada). La autorización del sistema
--  se maneja siempre por patentes (Composite: Rol → Familias → Patentes).
--
--  Separación de funciones del RFN2:
--    - RegistrarOrdenCompra → la registra el Repositor.
--    - AprobarCotizacion    → la aprueba/desaprueba el Gerente de Compras.
--  Asignando cada patente a un rol distinto se mantiene la separación;
--  el rol Administrador recibe ambas para poder operar el circuito completo.
--
--  Los Ids deben coincidir EXACTAMENTE con los valores del enum
--  PatenteEnum06AV (SER/Enums/PatenteEnum06AV.cs).
-- ============================================================

BEGIN TRANSACTION;
BEGIN TRY

    -- ── PATENTES ─────────────────────────────────────────────
    DECLARE @Patentes TABLE (Id NVARCHAR(450), Descripcion NVARCHAR(200));
    INSERT INTO @Patentes (Id, Descripcion) VALUES
        ('RegistrarOrdenCompra', 'Registrar una orden de compra'),
        ('AprobarCotizacion',    'Aprobar o desaprobar una cotización');

    INSERT INTO Patentes (Id, Descripcion)
    SELECT p.Id, p.Descripcion
    FROM   @Patentes p
    WHERE  NOT EXISTS (SELECT 1 FROM Patentes x WHERE x.Id = p.Id);

    -- ── ROL ADMINISTRADOR → PATENTES DIRECTAS ────────────────
    DECLARE @IdRolAdmin NVARCHAR(450);

    SELECT @IdRolAdmin = Id
    FROM   Roles
    WHERE  Descripcion = 'Administrador' OR Codigo = 'ADM';

    IF @IdRolAdmin IS NULL
        RAISERROR('No se encontró el rol Administrador (por Descripcion o Codigo=ADM).', 16, 1);

    INSERT INTO RolPatentes (IdRol, IdPatente)
    SELECT @IdRolAdmin, p.Id
    FROM   @Patentes p
    WHERE  NOT EXISTS (SELECT 1 FROM RolPatentes rp
                       WHERE rp.IdRol = @IdRolAdmin AND rp.IdPatente = p.Id);

    COMMIT TRANSACTION;
    PRINT 'Seed de patentes de acción de compras completado (asignadas al rol Administrador).';

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    PRINT 'Error en el seed de patentes de compras: ' + ERROR_MESSAGE();
END CATCH
GO

-- ############################################################
-- ##  32_sincronizar_patentes.sql
-- ############################################################
-- ============================================================
--  32_sincronizar_patentes.sql
--  SINCRONIZACIÓN COMPLETA DE PATENTES.
--
--  Este script es la red de seguridad del sistema de permisos: contiene
--  TODAS las patentes declaradas en el enum PatenteEnum06AV y se las
--  asigna al rol Administrador.
--
--  Por qué existe: cada vez que se agrega un valor al enum hay que sembrarlo
--  en la base, y si alguien se olvida la pantalla se abre pero la acción
--  falla con "el usuario no tiene el permiso X". Correr este script deja la
--  tabla Patentes alineada con el código, sin importar qué scripts previos
--  se hayan corrido.
--
--  Es idempotente: se puede ejecutar todas las veces que haga falta.
--  No borra ni revoca nada: sólo agrega lo que falta.
--
--  IMPORTANTE: las patentes se cargan en la sesión al iniciar sesión.
--  Después de correr este script hay que CERRAR SESIÓN Y VOLVER A ENTRAR
--  para que el usuario tome los permisos nuevos.
-- ============================================================

BEGIN TRANSACTION;
BEGIN TRY

    DECLARE @Patentes TABLE (Id NVARCHAR(450), Descripcion NVARCHAR(200));
    INSERT INTO @Patentes (Id, Descripcion) VALUES
        -- Usuarios
        ('VerUsuarios',               'Ver usuarios'),
        ('CrearUsuarios',             'Crear usuarios'),
        ('EditarUsuarios',            'Editar usuarios'),
        ('ActDesactivarUsuarios',     'Activar / desactivar usuarios'),
        ('DesbloquearUsuarios',       'Desbloquear usuarios'),
        -- Bitácora
        ('VerBitacora',               'Ver bitácora'),
        ('ExportarBitacora',          'Exportar bitácora'),
        -- Permisos
        ('GestionarRoles',            'Gestionar roles'),
        ('GestionarFamilias',         'Gestionar familias'),
        ('GestionarPatentes',         'Gestionar patentes'),
        -- Integridad
        ('RepararIntegridad',         'Reparar dígito verificador'),
        -- Dominio PC Factory
        ('GestionarClientes',         'Gestionar clientes'),
        ('GestionarComponentes',      'Gestionar componentes'),
        ('GestionarInsumos',          'Gestionar insumos'),
        ('GestionarProveedores',      'Gestionar proveedores'),
        ('GestionarLineasEnsamblaje', 'Gestionar líneas de ensamblaje'),
        ('GestionarVentas',           'Gestionar ventas'),
        ('GestionarEntregas',         'Entregar computadoras'),
        ('GestionarProduccion',       'Gestionar producción'),
        ('GestionarCompras',          'Gestionar compras'),
        ('GestionarModelosEstandar',  'Gestionar modelos estándar'),
        -- Acciones sensibles del circuito de compras (RFN2)
        ('RegistrarOrdenCompra',      'Registrar una orden de compra'),
        ('AprobarCotizacion',         'Aprobar o desaprobar una cotización'),
        -- Mesa de cotizaciones y reportes
        ('GestionarCotizaciones',     'Gestionar la mesa de cotizaciones'),
        ('VerReporteVentas',          'Ver el reporte de ventas y producción'),
        -- A03 Serialización
        ('Serializar',                'Serializar y des-serializar objetos');

    -- ── 1. Alta de las patentes que falten ───────────────────
    INSERT INTO Patentes (Id, Descripcion)
    SELECT p.Id, p.Descripcion
    FROM   @Patentes p
    WHERE  NOT EXISTS (SELECT 1 FROM Patentes x WHERE x.Id = p.Id);

    DECLARE @NuevasPatentes INT = @@ROWCOUNT;

    -- ── 2. Asignación directa al rol Administrador ───────────
    DECLARE @IdRolAdmin NVARCHAR(450);

    SELECT @IdRolAdmin = Id
    FROM   Roles
    WHERE  Descripcion = 'Administrador' OR Codigo = 'ADM';

    IF @IdRolAdmin IS NULL
        RAISERROR('No se encontró el rol Administrador (por Descripcion o Codigo=ADM).', 16, 1);

    -- Patentes que el Administrador ya recibe a través de sus familias (y subfamilias):
    -- esas NO se asignan además en forma directa, porque el sistema no permite que una
    -- patente esté repetida dentro del mismo rol (patrón Composite) y no dejaría iniciar sesión.
    DECLARE @PorFamilias TABLE (IdPatente NVARCHAR(100) PRIMARY KEY);
    ;WITH Arbol AS (
        SELECT rf.IdFamilia AS IdFamilia FROM RolFamilias rf WHERE rf.IdRol = @IdRolAdmin
        UNION ALL
        SELECT ff.IdHijo FROM FamiliaFamilias ff INNER JOIN Arbol a ON ff.IdPadre = a.IdFamilia
    )
    INSERT INTO @PorFamilias (IdPatente)
    SELECT DISTINCT fp.IdPatente
    FROM   Arbol a INNER JOIN FamiliaPatentes fp ON fp.IdFamilia = a.IdFamilia
    OPTION (MAXRECURSION 100);

    INSERT INTO RolPatentes (IdRol, IdPatente)
    SELECT @IdRolAdmin, p.Id
    FROM   @Patentes p
    WHERE  NOT EXISTS (SELECT 1 FROM RolPatentes rp
                       WHERE rp.IdRol = @IdRolAdmin AND rp.IdPatente = p.Id)
      AND  NOT EXISTS (SELECT 1 FROM @PorFamilias pf WHERE pf.IdPatente = p.Id);

    DECLARE @NuevasAsignaciones INT = @@ROWCOUNT;

    COMMIT TRANSACTION;

    PRINT 'Sincronización de patentes completada.';
    PRINT '  Patentes creadas:       ' + CAST(@NuevasPatentes AS VARCHAR(10));
    PRINT '  Asignadas al Admin:     ' + CAST(@NuevasAsignaciones AS VARCHAR(10));
    PRINT '  Recordá cerrar sesión y volver a entrar para tomar los permisos nuevos.';

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    PRINT 'Error sincronizando patentes: ' + ERROR_MESSAGE();
END CATCH
GO

-- ── Verificación: qué tiene hoy el rol Administrador ────────
SELECT p.Id AS Patente, p.Descripcion,
       CASE WHEN rp.IdPatente IS NULL THEN 'NO' ELSE 'SI' END AS TieneAdmin
FROM   Patentes p 
       LEFT JOIN RolPatentes rp
              ON rp.IdPatente = p.Id
             AND rp.IdRol = (SELECT TOP 1 Id FROM Roles
                             WHERE Descripcion = 'Administrador' OR Codigo = 'ADM')
ORDER BY TieneAdmin, p.Id;
GO

-- ############################################################
-- ##  33_liberar_lineas_trabadas.sql
-- ############################################################
-- ============================================================
--  33_liberar_lineas_trabadas.sql
--  CORRECCIÓN DE DATOS: líneas de ensamblaje ocupadas para siempre.
--
--  Qué pasaba: la línea se marcaba Disponible = 0 al planificar una orden,
--  pero sólo se volvía a marcar Disponible = 1 si la orden se desplanificaba.
--  Al finalizar una orden la línea quedaba tomada, y con todas las líneas
--  tomadas la pantalla de "Asignar línea" no ofrecía ninguna: era imposible
--  planificar una orden nueva.
--
--  El código ya se corrigió (OrdenProduccionBLL06AV.LiberarLinea se llama al
--  cerrar la orden). Este script arregla los datos que ya quedaron mal.
--
--  Criterio: una línea está realmente ocupada sólo si tiene alguna orden en
--  estado Planificada (1), En ensamblaje (2) o En revisión (5). Cualquier otra
--  línea vuelve al pool de disponibles.
--
--  Es idempotente: se puede correr todas las veces que haga falta.
-- ============================================================

BEGIN TRANSACTION;
BEGIN TRY

    DECLARE @Antes INT =
        (SELECT COUNT(*) FROM LineasEnsamblaje WHERE Disponible = 0);

    UPDATE l
    SET    l.Disponible = 1
    FROM   LineasEnsamblaje l
    WHERE  l.Disponible = 0
      AND  NOT EXISTS (
               SELECT 1
               FROM   OrdenesProduccion op
               WHERE  op.IdLinea = l.Id
                 AND  op.Estado IN (1, 2, 5)   -- Planificada, EnEnsamblaje, EnRevision
           );

    DECLARE @Liberadas INT = @@ROWCOUNT;

    COMMIT TRANSACTION;

    PRINT 'Liberación de líneas completada.';
    PRINT '  Estaban ocupadas: ' + CAST(@Antes AS VARCHAR(10));
    PRINT '  Liberadas:        ' + CAST(@Liberadas AS VARCHAR(10));

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    PRINT 'Error liberando líneas: ' + ERROR_MESSAGE();
END CATCH
GO

-- ── Verificación: estado real de cada línea ─────────────────
SELECT l.Id,
       l.Nombre,
       CASE WHEN l.Disponible = 1 THEN 'Disponible' ELSE 'Ocupada' END AS Estado,
       (SELECT COUNT(*) FROM OrdenesProduccion op
        WHERE op.IdLinea = l.Id AND op.Estado IN (1, 2, 5))            AS OrdenesActivas
FROM   LineasEnsamblaje l
ORDER  BY l.Id;
GO

-- ############################################################
-- ##  34_recepcion_parcial.sql
-- ############################################################
-- ============================================================
--  34_recepcion_parcial.sql
--  RECEPCIÓN DE MERCADERÍA CON CONTROL (RFN2, paso 5).
--
--  Antes, "recibir" una orden de compra asumía que llegaba todo lo pedido:
--  sumaba el stock completo y cerraba la orden. Ahora se declara qué llegó
--  realmente, como un control de recepción:
--    · se suma al stock sólo lo recibido;
--    · si llegó todo, la orden queda Finalizada (Estado = 2);
--    · si faltó algo, queda Recibida parcial (Estado = 3) y se puede recibir
--      el resto más adelante contra la MISMA orden.
--
--  Para saber cuánto falta hay que poder leer las recepciones ya registradas,
--  y para eso este script agrega los dos procedimientos de lectura que no
--  existían. NO cambia ninguna tabla: el detalle por componente y cantidad ya
--  se guardaba en FacturaCompraDetalle, y el estado nuevo es sólo un valor más
--  en la columna Estado de OrdenesCompra.
--
--  Es idempotente.
-- ============================================================

-- Recepciones registradas contra una orden de compra, de la más vieja a la más nueva.
IF OBJECT_ID(N'dbo.sp_FacturaCompra_ObtenerPorOrden', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_FacturaCompra_ObtenerPorOrden AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_FacturaCompra_ObtenerPorOrden
    @IdOrdenCompra NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  f.NumeroFactura,
            f.IdOrdenCompra,
            f.FechaEmision,
            f.FechaEntrega,
            f.Total,
            f.Observaciones
    FROM    FacturaCompra f
    WHERE   f.IdOrdenCompra = @IdOrdenCompra
    ORDER BY f.FechaEmision;
END
GO

-- Detalle de una recepción: qué componente llegó y cuántas unidades.
-- Devuelve las mismas columnas de componente que sp_OrdenCompra_ObtenerDetalle,
-- para que la capa MPP use el mismo mapeo.
IF OBJECT_ID(N'dbo.sp_FacturaCompra_ObtenerDetalle', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_FacturaCompra_ObtenerDetalle AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_FacturaCompra_ObtenerDetalle
    @NumeroFactura NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  d.CodigoComponente, d.Cantidad,
            c.Descripcion, c.Marca, c.Modelo, c.PrecioUnitario,
            c.Stock, c.StockMinimo, c.Tipo
    FROM    FacturaCompraDetalle d
            JOIN Componentes c ON c.Codigo = d.CodigoComponente
    WHERE   d.NumeroFactura = @NumeroFactura
    ORDER BY c.Descripcion;
END
GO

PRINT 'Procedimientos de lectura de recepciones creados/actualizados.';
PRINT 'Estados de OrdenesCompra: 0=Pendiente, 1=Enviada, 2=Finalizada, 3=Recibida parcial.';
GO

-- ── Verificación: recepciones por orden y cuánto falta ──────
SELECT  oc.NumeroCompra,
        CASE oc.Estado
             WHEN 0 THEN 'Pendiente'
             WHEN 1 THEN 'Enviada'
             WHEN 2 THEN 'Finalizada'
             WHEN 3 THEN 'Recibida parcial'
             ELSE CAST(oc.Estado AS VARCHAR(10))
        END                                    AS Estado,
        d.CodigoComponente,
        d.Cantidad                             AS Pedido,
        ISNULL(SUM(fd.Cantidad), 0)            AS Recibido,
        d.Cantidad - ISNULL(SUM(fd.Cantidad), 0) AS Pendiente
FROM    OrdenesCompra oc
        JOIN OrdenCompraDetalle d ON d.IdOrdenCompra = oc.Id
        LEFT JOIN FacturaCompra f ON f.IdOrdenCompra = oc.Id
        LEFT JOIN FacturaCompraDetalle fd
               ON fd.NumeroFactura = f.NumeroFactura
              AND fd.CodigoComponente = d.CodigoComponente
GROUP BY oc.NumeroCompra, oc.Estado, d.CodigoComponente, d.Cantidad
ORDER BY oc.NumeroCompra, d.CodigoComponente;
GO

-- ############################################################
-- ##  35_computadora_modelo_origen.sql
-- ############################################################
-- ============================================================
--  35_computadora_modelo_origen.sql
--  MODELO DE ORIGEN DE CADA COMPUTADORA VENDIDA (RFN1 · patrón Builder).
--
--  El armado de computadoras usa ahora el patrón Builder (BLL/Armado). El
--  ComputadoraEstandarBuilder06AV, además de nombrar el equipo, lo deja
--  vinculado al modelo del catálogo del que sale: Computadora06AV.ModeloOrigen.
--  Hasta ahora ese dato se perdía: la venta de una "PC Gamer" guardaba el
--  nombre como texto, pero no QUÉ modelo se vendió.
--
--  Este script:
--    1. Agrega Computadoras.IdModeloOrigen (INT NULL, FK a ModelosEstandar).
--         NULL  → equipo armado a medida ("Armá tu PC").
--         valor → equipo de catálogo.
--       La FK es ON DELETE SET NULL: borrar un modelo del catálogo no se
--       bloquea por las ventas que ya tuvo; esas computadoras conservan sus
--       componentes y su nombre, y sólo pierden el vínculo.
--    2. Completa el dato en las computadoras que ya existen: las estándar
--       cuyo nombre coincide con UN modelo del catálogo (es el caso de los
--       datos de demostración).
--    3. Redefine sp_Computadoras_Agregar (nuevo parámetro @IdModeloOrigen,
--       opcional) y sp_Computadoras_ObtenerPorId (devuelve el modelo).
--
--  Es idempotente: se puede correr varias veces.
--
--  ⚠  DÍGITO VERIFICADOR
--  Computadoras es una tabla protegida por DVH/DVV. Al agregarle una columna
--  cambian sus dígitos, así que en el próximo ingreso el sistema va a marcar
--  la tabla Computadoras como inconsistente. Es esperable: entrar con un
--  usuario que tenga la patente RepararIntegridad (admin) y en la pantalla
--  de reparación elegir "Recalcular dígito verificador".
--
--  ORDEN: correr este script ANTES de usar la versión nueva de la
--  aplicación. La app manda @IdModeloOrigen al registrar cada venta.
-- ============================================================

-- ── 1) Columna + FK + índice ─────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.columns
               WHERE object_id = OBJECT_ID('Computadoras') AND name = 'IdModeloOrigen')
BEGIN
    ALTER TABLE Computadoras ADD IdModeloOrigen INT NULL;
    PRINT '   Columna Computadoras.IdModeloOrigen agregada.';
END
ELSE
    PRINT '   La columna Computadoras.IdModeloOrigen ya existía.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Computadora_ModeloOrigen')
BEGIN
    ALTER TABLE Computadoras
        ADD CONSTRAINT FK_Computadora_ModeloOrigen
        FOREIGN KEY (IdModeloOrigen) REFERENCES ModelosEstandar(Id)
        ON DELETE SET NULL;
    PRINT '   FK Computadoras.IdModeloOrigen -> ModelosEstandar.Id creada.';
END
GO

-- Para contar ventas por modelo sin recorrer toda la tabla.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Computadoras_ModeloOrigen')
    CREATE INDEX IX_Computadoras_ModeloOrigen ON Computadoras (IdModeloOrigen);
GO

-- ── 2) Completar las computadoras existentes ─────────────────
-- Sólo las estándar (TipoConfiguracion = 0) cuyo nombre coincide con
-- exactamente UN modelo: si hubiera dos modelos con el mismo nombre no se
-- adivina cuál fue, y la fila queda en NULL.
UPDATE c
SET    c.IdModeloOrigen = m.Id
FROM   Computadoras c
       JOIN ModelosEstandar m ON m.Nombre = c.Nombre
WHERE  c.TipoConfiguracion = 0
  AND  c.IdModeloOrigen IS NULL
  AND  (SELECT COUNT(*) FROM ModelosEstandar m2 WHERE m2.Nombre = c.Nombre) = 1;

PRINT '   Computadoras existentes vinculadas a su modelo: ' + CAST(@@ROWCOUNT AS VARCHAR(10));
GO

-- ── 3) Procedimientos ────────────────────────────────────────
-- @IdModeloOrigen es opcional (DEFAULT NULL): un llamado con los tres
-- parámetros de antes sigue funcionando y registra un equipo sin modelo.
IF OBJECT_ID(N'dbo.sp_Computadoras_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Computadoras_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Computadoras_Agregar
    @Nombre            NVARCHAR(150),
    @TipoConfiguracion INT,
    @PrecioTotal       DECIMAL(12,2),
    @IdModeloOrigen    INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Computadoras (Nombre, TipoConfiguracion, PrecioTotal, IdModeloOrigen)
    VALUES (@Nombre, @TipoConfiguracion, @PrecioTotal, @IdModeloOrigen);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS NuevoId;
END
GO

IF OBJECT_ID(N'dbo.sp_Computadoras_ObtenerPorId', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Computadoras_ObtenerPorId AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Computadoras_ObtenerPorId
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT  c.Id, c.Nombre, c.TipoConfiguracion, c.PrecioTotal,
            c.IdModeloOrigen,
            m.Nombre       AS ModeloNombre,
            m.Descripcion  AS ModeloDescripcion
    FROM    Computadoras c
            LEFT JOIN ModelosEstandar m ON m.Id = c.IdModeloOrigen
    WHERE   c.Id = @Id;
END
GO

-- ── Verificación ─────────────────────────────────────────────
-- Una fila por computadora: de qué modelo salió, o "(a medida)".
SELECT  c.Id,
        c.Nombre,
        CASE c.TipoConfiguracion WHEN 0 THEN 'Estandar' ELSE 'Configurable' END AS Tipo,
        ISNULL(m.Nombre, '(a medida)') AS ModeloOrigen
FROM    Computadoras c
        LEFT JOIN ModelosEstandar m ON m.Id = c.IdModeloOrigen
ORDER BY c.Id;
GO

PRINT '>>> 35: Computadoras.IdModeloOrigen listo.';
PRINT '    Recordá: en el próximo ingreso, recalcular el dígito verificador';
PRINT '    (usuario con patente RepararIntegridad > "Recalcular dígito verificador").';
GO

-- ############################################################
-- ##  36_reporte_ventas_produccion.sql
-- ############################################################
-- 36_reporte_ventas_produccion.sql
-- Reporte RF1 (ventas y producción): índice por fecha de venta,
-- sp_Reporte_VentasProduccion y la patente VerReporteVentas para el Administrador.
--
-- Requiere los scripts 20, 24, 25, 28 y 35 (usa Computadoras.IdModeloOrigen).
-- Idempotente.
--
-- Agrega filas en Patentes y RolPatentes, que tienen dígito verificador: después
-- de correrlo hay que recalcularlo, y cerrar sesión para tomar la patente nueva.

-- El reporte filtra por período; sin este índice recorre toda la tabla Ventas.
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = 'IX_Ventas_FechaVenta' AND object_id = OBJECT_ID('Ventas'))
    CREATE NONCLUSTERED INDEX IX_Ventas_FechaVenta
        ON Ventas (FechaVenta)
        INCLUDE (DniCliente, IdComputadora, FechaEntregaEstimada, Estado, UsuarioRegistro);
GO

-- Una fila por venta. @Desde y @Hasta son inclusivos; los demás filtros en NULL no filtran.
-- Total es Computadoras.PrecioTotal, el precio congelado al vender.
-- FechaEntrega es la del cobro del saldo final: la entrega no guarda fecha propia.
IF OBJECT_ID(N'dbo.sp_Reporte_VentasProduccion', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Reporte_VentasProduccion AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Reporte_VentasProduccion
    @Desde             DATE,
    @Hasta             DATE,
    @Estado            INT           = NULL,
    @TipoConfiguracion INT           = NULL,
    @Cliente           NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- FechaVenta tiene hora: "< día siguiente" incluye todo el último día y deja usar el índice.
    DECLARE @HastaExclusivo DATETIME = DATEADD(DAY, 1, CAST(@Hasta AS DATETIME));
    -- Se escapan %, _ y [ para buscar el texto literal. El [ va primero para no
    -- volver a escapar los corchetes que agregan los otros dos reemplazos.
    DECLARE @Texto NVARCHAR(300) = LTRIM(RTRIM(ISNULL(@Cliente, N'')));
    SET @Texto = REPLACE(REPLACE(REPLACE(@Texto, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]');
    DECLARE @Patron NVARCHAR(310) = CASE WHEN @Texto = N'' THEN NULL ELSE N'%' + @Texto + N'%' END;

    SELECT  v.NumeroVenta,
            v.FechaVenta,
            v.Estado                                   AS EstadoVenta,
            v.UsuarioRegistro,
            c.Dni,
            c.Apellido + N', ' + c.Nombre              AS Cliente,
            pc.Nombre                                  AS Equipo,
            pc.TipoConfiguracion,
            m.Nombre                                   AS ModeloOrigen,
            pc.PrecioTotal                             AS Total,
            ISNULL(pg.Sena, 0)                         AS Sena,
            ISNULL(pg.SaldoCobrado, 0)                 AS SaldoCobrado,
            pg.FechaEntrega,
            op.NumeroOrden,
            op.Estado                                  AS EstadoOrden,
            l.Nombre                                   AS Linea,
            op.NumeroSerie,
            op.FechaCierre,
            COALESCE(op.FechaEntregaEstimada, v.FechaEntregaEstimada) AS FechaEntregaComprometida
    FROM    Ventas v
            INNER JOIN Clientes     c  ON c.Dni = v.DniCliente
            INNER JOIN Computadoras pc ON pc.Id = v.IdComputadora
            LEFT  JOIN ModelosEstandar   m  ON m.Id = pc.IdModeloOrigen
            LEFT  JOIN OrdenesProduccion op ON op.NumeroVenta = v.NumeroVenta
            LEFT  JOIN LineasEnsamblaje  l  ON l.Id = op.IdLinea
            OUTER APPLY (
                SELECT  SUM(CASE WHEN p.Tipo = 0 THEN p.Monto ELSE 0 END) AS Sena,
                        SUM(CASE WHEN p.Tipo = 1 THEN p.Monto ELSE 0 END) AS SaldoCobrado,
                        MAX(CASE WHEN p.Tipo = 1 THEN p.Fecha END)       AS FechaEntrega
                FROM    Pagos p
                WHERE   p.NumeroVenta = v.NumeroVenta
            ) pg
    WHERE   v.FechaVenta >= @Desde
      AND   v.FechaVenta <  @HastaExclusivo
      AND  (@Estado IS NULL            OR v.Estado = @Estado)
      AND  (@TipoConfiguracion IS NULL OR pc.TipoConfiguracion = @TipoConfiguracion)
      AND  (@Patron IS NULL
            OR c.Dni      LIKE @Patron
            OR c.Apellido LIKE @Patron
            OR c.Nombre   LIKE @Patron)
    ORDER BY v.FechaVenta DESC, v.NumeroVenta DESC;
END
GO

-- GestionarCotizaciones está en PatenteEnum06AV pero ningún script la sembraba:
-- sin ella el módulo de cotizaciones no aparece en el menú.
BEGIN TRANSACTION;
BEGIN TRY

    DECLARE @Patentes TABLE (Id NVARCHAR(450), Descripcion NVARCHAR(200));
    INSERT INTO @Patentes (Id, Descripcion) VALUES
        ('VerReporteVentas',      'Ver el reporte de ventas y producción'),
        ('GestionarCotizaciones', 'Gestionar la mesa de cotizaciones');

    INSERT INTO Patentes (Id, Descripcion)
    SELECT p.Id, p.Descripcion
    FROM   @Patentes p
    WHERE  NOT EXISTS (SELECT 1 FROM Patentes x WHERE x.Id = p.Id);

    DECLARE @IdRolAdmin NVARCHAR(450);
    SELECT @IdRolAdmin = Id FROM Roles WHERE Descripcion = 'Administrador' OR Codigo = 'ADM';

    IF @IdRolAdmin IS NULL
        RAISERROR('No se encontró el rol Administrador (por Descripcion o Codigo=ADM).', 16, 1);

    INSERT INTO RolPatentes (IdRol, IdPatente)
    SELECT @IdRolAdmin, p.Id
    FROM   @Patentes p
    WHERE  NOT EXISTS (SELECT 1 FROM RolPatentes rp
                       WHERE rp.IdRol = @IdRolAdmin AND rp.IdPatente = p.Id);

    COMMIT TRANSACTION;
    PRINT '   Patentes VerReporteVentas y GestionarCotizaciones asignadas al Administrador.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'Error sembrando las patentes del reporte: ' + ERROR_MESSAGE();
END CATCH
GO

-- Verificación: el reporte del último año.
DECLARE @d DATE = DATEADD(YEAR, -1, CAST(GETDATE() AS DATE)),
        @h DATE = CAST(GETDATE() AS DATE);
EXEC sp_Reporte_VentasProduccion @Desde = @d, @Hasta = @h;
GO

PRINT '>>> 36: Reporte RF1 (ventas y producción) listo.';
PRINT '    Recordá: cerrar sesión, volver a entrar y recalcular el dígito verificador.';
GO

-- ############################################################
-- ##  37_serializacion.sql
-- ############################################################
-- 37_serializacion.sql
-- A03 Serialización: patente Serializar para el Administrador.
--
-- La serialización no crea tablas: graba y lee archivos XML. Lo único que necesita
-- la base es la patente, y los eventos van a la Bitacora que ya existe
-- (módulo Serializacion, categorías Serializacion y Deserializacion).
-- Idempotente.
--
-- Agrega filas en Patentes y RolPatentes, que tienen dígito verificador: después
-- de correrlo hay que recalcularlo, y cerrar sesión para tomar la patente nueva.

BEGIN TRANSACTION;
BEGIN TRY

    IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'Serializar')
        INSERT INTO Patentes (Id, Descripcion)
        VALUES ('Serializar', 'Serializar y des-serializar objetos');

    DECLARE @IdRolAdmin NVARCHAR(450);
    SELECT @IdRolAdmin = Id FROM Roles WHERE Descripcion = 'Administrador' OR Codigo = 'ADM';

    IF @IdRolAdmin IS NULL
        RAISERROR('No se encontró el rol Administrador (por Descripcion o Codigo=ADM).', 16, 1);

    IF NOT EXISTS (SELECT 1 FROM RolPatentes WHERE IdRol = @IdRolAdmin AND IdPatente = 'Serializar')
        INSERT INTO RolPatentes (IdRol, IdPatente) VALUES (@IdRolAdmin, 'Serializar');

    COMMIT TRANSACTION;
    PRINT '   Patente Serializar asignada al Administrador.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'Error sembrando la patente Serializar: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT '>>> 37: A03 Serialización lista.';
PRINT '    Recordá: cerrar sesión, volver a entrar y recalcular el dígito verificador.';
GO

-- ############################################################
-- ##  38_cotizacion_precio_por_item.sql
-- ############################################################
-- 38_cotizacion_precio_por_item.sql
-- RFN2: la cotización guarda el precio unitario de cada componente de la orden.
--
--   · Tabla PedidoCotizacionDetalle: una línea por componente con su cantidad y el
--     precio unitario que ofreció el proveedor.
--   · sp_Cotizacion_AgregarConDetalle: graba cabecera y líneas en una transacción;
--     PedidosCotizacion.Costo queda como la suma de precio × cantidad.
--   · sp_Cotizacion_ObtenerDetalle: las líneas con los datos del componente.
--
-- Las cotizaciones anteriores quedan como estaban (solo total): la aplicación las
-- sigue mostrando y, al recibir, prorratea el total por unidades.
-- Requiere 26_pcfactory_compras.sql. Idempotente.
--
-- La tabla nueva es protegida (dígito verificador): después de correrlo hay que
-- recalcularlo.

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'PedidoCotizacionDetalle')
CREATE TABLE PedidoCotizacionDetalle (
    NumeroCotizacion NVARCHAR(30)  NOT NULL,
    CodigoComponente NVARCHAR(50)  NOT NULL,
    Cantidad         INT           NOT NULL,
    PrecioUnitario   DECIMAL(18,2) NOT NULL,
    CONSTRAINT PK_PCD PRIMARY KEY (NumeroCotizacion, CodigoComponente),
    CONSTRAINT FK_PCD_Cotizacion FOREIGN KEY (NumeroCotizacion) REFERENCES PedidosCotizacion(Numero) ON DELETE CASCADE,
    CONSTRAINT FK_PCD_Componente FOREIGN KEY (CodigoComponente) REFERENCES Componentes(Codigo),
    CONSTRAINT CK_PCD_Cantidad CHECK (Cantidad > 0),
    CONSTRAINT CK_PCD_Precio   CHECK (PrecioUnitario > 0)
);
GO

-- @Detalle: <detalle><d c="CPU-001" q="8" p="120.50"/>...</detalle>
-- El total se calcula acá con los mismos subtotales redondeados que usa la BLL.
IF OBJECT_ID(N'dbo.sp_Cotizacion_AgregarConDetalle', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Cotizacion_AgregarConDetalle AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Cotizacion_AgregarConDetalle
    @Numero        NVARCHAR(30),
    @IdOrdenCompra NVARCHAR(30),
    @IdProveedor   INT,
    @Condiciones   NVARCHAR(500),
    @Detalle       XML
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
        THROW 50001, 'La cotización no tiene líneas.', 1;

    BEGIN TRANSACTION;

    INSERT INTO PedidosCotizacion (Numero, IdOrdenCompra, IdProveedor, Estado, Costo, Condiciones)
    SELECT @Numero, @IdOrdenCompra, @IdProveedor, 0 /*PorAprobar*/,
           SUM(ROUND(Cantidad * Precio, 2)), @Condiciones
    FROM   @Lineas;

    INSERT INTO PedidoCotizacionDetalle (NumeroCotizacion, CodigoComponente, Cantidad, PrecioUnitario)
    SELECT @Numero, Codigo, Cantidad, Precio FROM @Lineas;

    COMMIT TRANSACTION;
END
GO

-- PrecioCotizado es el de la oferta; PrecioUnitario, el del catálogo (lo usa el mapeo del componente).
IF OBJECT_ID(N'dbo.sp_Cotizacion_ObtenerDetalle', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Cotizacion_ObtenerDetalle AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Cotizacion_ObtenerDetalle @Numero NVARCHAR(30) AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.CodigoComponente, d.Cantidad, d.PrecioUnitario AS PrecioCotizado,
           c.Descripcion, c.Marca, c.Modelo, c.PrecioUnitario, c.Stock, c.StockMinimo, c.Tipo
    FROM   PedidoCotizacionDetalle d
           INNER JOIN Componentes c ON c.Codigo = d.CodigoComponente
    WHERE  d.NumeroCotizacion = @Numero
    ORDER  BY c.Tipo, d.CodigoComponente;
END
GO

PRINT '>>> 38: precio por ítem en las cotizaciones listo.';
PRINT '    Recordá: recalcular el dígito verificador.';
GO

-- ############################################################
-- ##  39_compatibilidad_componentes.sql
-- ############################################################
-- ============================================================
--  39_compatibilidad_componentes.sql
--  ESPECIFICACIONES TÉCNICAS Y COMPATIBILIDAD DE COMPONENTES (RFN1).
--
--  El armado de la PC ("Armá tu PC" y modelos estándar) valida que las
--  piezas funcionen juntas:
--    · Plataforma y socket: procesador ↔ placa madre ↔ refrigeración.
--    · Memoria: tipo DDR4/DDR5, velocidad, ranuras y capacidad de la placa.
--    · Energía: la fuente cubre el consumo estimado con margen.
--    · Gabinete: admite el formato de la placa (ATX, Micro-ATX, Mini-ITX).
--    · Temperatura y overclock: el cooler soporta el TDP del procesador;
--      procesador desbloqueado en placa que no permite overclock.
--
--  Este script:
--    1. Crea ComponenteEspecificaciones (una fila por componente, opcional).
--    2. Agrega ModeloEstandarComponentes.Cantidad: un modelo estándar puede
--       llevar varios módulos de la misma memoria (p. ej. 2 × 16 GB).
--    3. Crea/redefine los procedimientos almacenados.
--    4. Carga las especificaciones de los componentes de demostración.
--    5. Corrige los modelos de demostración que mezclaban Intel y AMD.
--    6. Crea ReglasCompatibilidad: las reglas del sistema (se activan o
--       desactivan, se elige si bloquean o advierten y se ajustan sus
--       valores) y las reglas propias que el administrador agrega desde la
--       pantalla "Reglas de compatibilidad" (patente GestionarCompatibilidad).
--    7. Vacía la tabla DV: en el próximo ingreso el sistema recalcula la
--       línea base del dígito verificador (FRMLogin → SinLineaBase).
--
--  Es idempotente: se puede correr varias veces.
--  Los componentes sin fila en ComponenteEspecificaciones siguen funcionando:
--  la aplicación estima sus datos a partir de la marca, el modelo y la
--  descripción, y se pueden corregir desde el ABM de componentes.
-- ============================================================

SET NOCOUNT ON;
GO

-- ── 1) Tabla de especificaciones ─────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'ComponenteEspecificaciones')
CREATE TABLE ComponenteEspecificaciones (
    CodigoComponente      NVARCHAR(50)  NOT NULL
        CONSTRAINT PK_ComponenteEspecificaciones PRIMARY KEY,
    Plataforma            NVARCHAR(10)  NULL,   -- AMD | Intel (procesador y placa madre)
    Socket                NVARCHAR(100) NULL,   -- AM4, AM5, LGA1700… (refrigeración: lista separada por comas)
    TipoMemoria           NVARCHAR(10)  NULL,   -- DDR4 | DDR5 (placa madre y memoria)
    FrecuenciaMemoriaMhz  INT           NULL,   -- memoria: velocidad · placa: máxima sin overclock
    CapacidadGb           INT           NULL,   -- memoria: capacidad de cada módulo
    SlotsMemoria          INT           NULL,   -- placa madre: ranuras de memoria
    MemoriaMaximaGb       INT           NULL,   -- placa madre: memoria total admitida
    Formato               NVARCHAR(20)  NULL,   -- ATX | MicroATX | MiniITX (placa: el suyo · gabinete: el mayor que admite)
    ConsumoW              INT           NULL,   -- consumo / TDP
    PotenciaW             INT           NULL,   -- fuente: potencia nominal
    TdpSoportadoW         INT           NULL,   -- refrigeración: TDP máximo que disipa
    GraficosIntegrados    BIT           NULL,   -- procesador: tiene salida de video propia
    Desbloqueado          BIT           NULL,   -- procesador: admite overclock (Intel K, AMD Ryzen)
    PermiteOverclock      BIT           NULL,   -- placa madre: chipset con overclock de CPU (Intel Z, AMD B/X)
    CONSTRAINT FK_ComponenteEspecificaciones_Componentes
        FOREIGN KEY (CodigoComponente) REFERENCES Componentes(Codigo)
);
GO

-- ── 2) Cantidad en los componentes de un modelo estándar ─────
IF NOT EXISTS (SELECT 1 FROM sys.columns
               WHERE object_id = OBJECT_ID('ModeloEstandarComponentes') AND name = 'Cantidad')
    ALTER TABLE ModeloEstandarComponentes
        ADD Cantidad INT NOT NULL CONSTRAINT DF_ModeloComp_Cantidad DEFAULT (1);
GO

-- ── 3) Procedimientos ────────────────────────────────────────
IF OBJECT_ID(N'dbo.sp_Especificaciones_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Especificaciones_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Especificaciones_ObtenerTodas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CodigoComponente, Plataforma, Socket, TipoMemoria, FrecuenciaMemoriaMhz, CapacidadGb,
           SlotsMemoria, MemoriaMaximaGb, Formato, ConsumoW, PotenciaW, TdpSoportadoW,
           GraficosIntegrados, Desbloqueado, PermiteOverclock
    FROM   ComponenteEspecificaciones;
END
GO

IF OBJECT_ID(N'dbo.sp_Especificaciones_ObtenerPorCodigo', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Especificaciones_ObtenerPorCodigo AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Especificaciones_ObtenerPorCodigo
    @Codigo NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CodigoComponente, Plataforma, Socket, TipoMemoria, FrecuenciaMemoriaMhz, CapacidadGb,
           SlotsMemoria, MemoriaMaximaGb, Formato, ConsumoW, PotenciaW, TdpSoportadoW,
           GraficosIntegrados, Desbloqueado, PermiteOverclock
    FROM   ComponenteEspecificaciones
    WHERE  CodigoComponente = @Codigo;
END
GO

IF OBJECT_ID(N'dbo.sp_Especificaciones_Guardar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Especificaciones_Guardar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Especificaciones_Guardar
    @Codigo               NVARCHAR(50),
    @Plataforma           NVARCHAR(10)  = NULL,
    @Socket               NVARCHAR(100) = NULL,
    @TipoMemoria          NVARCHAR(10)  = NULL,
    @FrecuenciaMemoriaMhz INT           = NULL,
    @CapacidadGb          INT           = NULL,
    @SlotsMemoria         INT           = NULL,
    @MemoriaMaximaGb      INT           = NULL,
    @Formato              NVARCHAR(20)  = NULL,
    @ConsumoW             INT           = NULL,
    @PotenciaW            INT           = NULL,
    @TdpSoportadoW        INT           = NULL,
    @GraficosIntegrados   BIT           = NULL,
    @Desbloqueado         BIT           = NULL,
    @PermiteOverclock     BIT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Componentes WHERE Codigo = @Codigo)
        THROW 51010, 'El componente no existe.', 1;

    IF EXISTS (SELECT 1 FROM ComponenteEspecificaciones WHERE CodigoComponente = @Codigo)
        UPDATE ComponenteEspecificaciones
        SET    Plataforma = @Plataforma, Socket = @Socket, TipoMemoria = @TipoMemoria,
               FrecuenciaMemoriaMhz = @FrecuenciaMemoriaMhz, CapacidadGb = @CapacidadGb,
               SlotsMemoria = @SlotsMemoria, MemoriaMaximaGb = @MemoriaMaximaGb, Formato = @Formato,
               ConsumoW = @ConsumoW, PotenciaW = @PotenciaW, TdpSoportadoW = @TdpSoportadoW,
               GraficosIntegrados = @GraficosIntegrados, Desbloqueado = @Desbloqueado,
               PermiteOverclock = @PermiteOverclock
        WHERE  CodigoComponente = @Codigo;
    ELSE
        INSERT INTO ComponenteEspecificaciones
               (CodigoComponente, Plataforma, Socket, TipoMemoria, FrecuenciaMemoriaMhz, CapacidadGb,
                SlotsMemoria, MemoriaMaximaGb, Formato, ConsumoW, PotenciaW, TdpSoportadoW,
                GraficosIntegrados, Desbloqueado, PermiteOverclock)
        VALUES (@Codigo, @Plataforma, @Socket, @TipoMemoria, @FrecuenciaMemoriaMhz, @CapacidadGb,
                @SlotsMemoria, @MemoriaMaximaGb, @Formato, @ConsumoW, @PotenciaW, @TdpSoportadoW,
                @GraficosIntegrados, @Desbloqueado, @PermiteOverclock);
END
GO

IF OBJECT_ID(N'dbo.sp_ModeloEstandar_ObtenerComponentes', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ModeloEstandar_ObtenerComponentes AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ModeloEstandar_ObtenerComponentes
    @IdModelo INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CodigoComponente, Cantidad FROM ModeloEstandarComponentes WHERE IdModelo = @IdModelo;
END
GO

IF OBJECT_ID(N'dbo.sp_ModeloEstandar_AgregarComponente', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ModeloEstandar_AgregarComponente AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ModeloEstandar_AgregarComponente
    @IdModelo INT, @CodigoComponente NVARCHAR(50), @Cantidad INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF @Cantidad IS NULL OR @Cantidad < 1 SET @Cantidad = 1;
    IF EXISTS (SELECT 1 FROM ModeloEstandarComponentes
               WHERE IdModelo = @IdModelo AND CodigoComponente = @CodigoComponente)
        UPDATE ModeloEstandarComponentes SET Cantidad = @Cantidad
        WHERE  IdModelo = @IdModelo AND CodigoComponente = @CodigoComponente;
    ELSE
        INSERT INTO ModeloEstandarComponentes (IdModelo, CodigoComponente, Cantidad)
        VALUES (@IdModelo, @CodigoComponente, @Cantidad);
END
GO

-- ── 4) Especificaciones de los componentes de demostración ───
--  Solo se cargan si el componente existe y todavía no tiene especificación.
DECLARE @E TABLE (
    Codigo NVARCHAR(50) PRIMARY KEY, Plataforma NVARCHAR(10), Socket NVARCHAR(100), TipoMemoria NVARCHAR(10),
    Frecuencia INT, CapacidadGb INT, Slots INT, MaxGb INT, Formato NVARCHAR(20), ConsumoW INT, PotenciaW INT,
    TdpSoportado INT, Graficos BIT, Desbloqueado BIT, PermiteOc BIT);

INSERT INTO @E VALUES
 -- Procesadores                  plataforma socket       mem   MHz   GB  slots maxGB formato  W    fuente cooler iGPU  OC   placaOC
 (N'CPU-001',  N'Intel', N'LGA1700', NULL,  NULL, NULL, NULL, NULL, NULL,       65, NULL, NULL, 1, 0, NULL),  -- Core i5-12400
 (N'CPU-002',  N'AMD',   N'AM4',     NULL,  NULL, NULL, NULL, NULL, NULL,       65, NULL, NULL, 0, 1, NULL),  -- Ryzen 5 5600 (sin video)
 (N'CPU-003',  N'Intel', N'LGA1700', NULL,  NULL, NULL, NULL, NULL, NULL,       65, NULL, NULL, 1, 0, NULL),  -- Core i7-13700
 (N'CPU-004',  N'AMD',   N'AM5',     NULL,  NULL, NULL, NULL, NULL, NULL,       65, NULL, NULL, 1, 1, NULL),  -- Ryzen 7 7700
 (N'CPU-005',  N'Intel', N'LGA1700', NULL,  NULL, NULL, NULL, NULL, NULL,       60, NULL, NULL, 1, 0, NULL),  -- Core i3-12100
 -- Memorias
 (N'RAM-001',  NULL, NULL, N'DDR4', 3200, 16, NULL, NULL, NULL,  5, NULL, NULL, NULL, NULL, NULL),
 (N'RAM-002',  NULL, NULL, N'DDR4', 3600, 32, NULL, NULL, NULL,  5, NULL, NULL, NULL, NULL, NULL),
 (N'RAM-003',  NULL, NULL, N'DDR5', 6000, 32, NULL, NULL, NULL,  6, NULL, NULL, NULL, NULL, NULL),
 (N'RAM-004',  NULL, NULL, N'DDR4', 3200,  8, NULL, NULL, NULL,  4, NULL, NULL, NULL, NULL, NULL),
 -- Discos
 (N'SSD-001',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,  7, NULL, NULL, NULL, NULL, NULL),
 (N'SSD-002',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,  5, NULL, NULL, NULL, NULL, NULL),
 (N'SSD-003',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,  8, NULL, NULL, NULL, NULL, NULL),
 (N'HDD-001',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,  8, NULL, NULL, NULL, NULL, NULL),
 (N'HDD-002',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,  7, NULL, NULL, NULL, NULL, NULL),
 -- Placas madre
 (N'MB-001',   N'Intel', N'LGA1700', N'DDR4', 3200, NULL, 4, 128, N'ATX',      50, NULL, NULL, NULL, NULL, 0),  -- Prime B660
 (N'MB-002',   N'AMD',   N'AM4',     N'DDR4', 3200, NULL, 4, 128, N'ATX',      50, NULL, NULL, NULL, NULL, 1),  -- B550 Aorus
 (N'MB-003',   N'Intel', N'LGA1700', N'DDR5', 5600, NULL, 4, 192, N'ATX',      60, NULL, NULL, NULL, NULL, 1),  -- PRO Z790-P
 (N'MB-004',   N'AMD',   N'AM5',     N'DDR5', 5200, NULL, 4, 192, N'MicroATX', 50, NULL, NULL, NULL, NULL, 1),  -- B650M Pro RS
 (N'MB-005',   N'Intel', N'LGA1700', N'DDR4', 3200, NULL, 2,  64, N'MicroATX', 40, NULL, NULL, NULL, NULL, 0),  -- H610M S2H
 -- Fuentes
 (N'PSU-001',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 650, NULL, NULL, NULL, NULL),
 (N'PSU-002',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 850, NULL, NULL, NULL, NULL),
 (N'PSU-003',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 500, NULL, NULL, NULL, NULL),
 -- Gabinetes
 (N'GAB-001',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'ATX',      NULL, NULL, NULL, NULL, NULL, NULL),
 (N'GAB-002',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'ATX',      NULL, NULL, NULL, NULL, NULL, NULL),
 (N'GAB-003',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'MicroATX', NULL, NULL, NULL, NULL, NULL, NULL),
 -- Placas de video
 (N'GPU-001',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 170, NULL, NULL, NULL, NULL, NULL),
 (N'GPU-002',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 115, NULL, NULL, NULL, NULL, NULL),
 (N'GPU-003',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 220, NULL, NULL, NULL, NULL, NULL),
 (N'GPU-004',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 165, NULL, NULL, NULL, NULL, NULL),
 (N'GPU-005',  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,  75, NULL, NULL, NULL, NULL, NULL),
 -- Refrigeración
 (N'COOL-001', NULL, N'AM4,AM5,LGA1700', NULL, NULL, NULL, NULL, NULL, NULL, 4, NULL, 150, NULL, NULL, NULL),
 (N'COOL-002', NULL, N'AM4,AM5,LGA1700', NULL, NULL, NULL, NULL, NULL, NULL, 8, NULL, 250, NULL, NULL, NULL),
 (N'COOL-003', NULL, N'AM4,AM5,LGA1700', NULL, NULL, NULL, NULL, NULL, NULL, 3, NULL, 220, NULL, NULL, NULL);

INSERT INTO ComponenteEspecificaciones
       (CodigoComponente, Plataforma, Socket, TipoMemoria, FrecuenciaMemoriaMhz, CapacidadGb, SlotsMemoria,
        MemoriaMaximaGb, Formato, ConsumoW, PotenciaW, TdpSoportadoW, GraficosIntegrados, Desbloqueado, PermiteOverclock)
SELECT e.Codigo, e.Plataforma, e.Socket, e.TipoMemoria, e.Frecuencia, e.CapacidadGb, e.Slots,
       e.MaxGb, e.Formato, e.ConsumoW, e.PotenciaW, e.TdpSoportado, e.Graficos, e.Desbloqueado, e.PermiteOc
FROM   @E e
WHERE  EXISTS     (SELECT 1 FROM Componentes c WHERE c.Codigo = e.Codigo)
  AND  NOT EXISTS (SELECT 1 FROM ComponenteEspecificaciones x WHERE x.CodigoComponente = e.Codigo);

PRINT '   Especificaciones de demostración cargadas: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
GO

-- ── 5) Modelos de demostración que mezclaban plataformas ─────
--  El script 30 armó "PC Oficina" y "PC Básica" con Core i5 (Intel) sobre una
--  placa B550 (AMD), y "PC Gamer" con Ryzen 5 sobre una B660 (Intel). Con la
--  validación nueva esos modelos no se podrían vender: se intercambian las
--  placas. "PC Gamer" además usa un Ryzen 5 5600, que no tiene video propio,
--  así que se le agrega la RTX 3060 si no tiene placa de video.
UPDATE mc SET CodigoComponente = N'MB-001'
FROM   ModeloEstandarComponentes mc
WHERE  mc.CodigoComponente = N'MB-002'
  AND  EXISTS (SELECT 1 FROM ModeloEstandarComponentes x WHERE x.IdModelo = mc.IdModelo AND x.CodigoComponente = N'CPU-001')
  AND  NOT EXISTS (SELECT 1 FROM ModeloEstandarComponentes x WHERE x.IdModelo = mc.IdModelo AND x.CodigoComponente = N'MB-001')
  AND  EXISTS (SELECT 1 FROM Componentes c WHERE c.Codigo = N'MB-001');

UPDATE mc SET CodigoComponente = N'MB-002'
FROM   ModeloEstandarComponentes mc
WHERE  mc.CodigoComponente = N'MB-001'
  AND  EXISTS (SELECT 1 FROM ModeloEstandarComponentes x WHERE x.IdModelo = mc.IdModelo AND x.CodigoComponente = N'CPU-002')
  AND  NOT EXISTS (SELECT 1 FROM ModeloEstandarComponentes x WHERE x.IdModelo = mc.IdModelo AND x.CodigoComponente = N'MB-002')
  AND  EXISTS (SELECT 1 FROM Componentes c WHERE c.Codigo = N'MB-002');

INSERT INTO ModeloEstandarComponentes (IdModelo, CodigoComponente, Cantidad)
SELECT mc.IdModelo, N'GPU-001', 1
FROM   ModeloEstandarComponentes mc
WHERE  mc.CodigoComponente = N'CPU-002'
  AND  EXISTS (SELECT 1 FROM Componentes c WHERE c.Codigo = N'GPU-001' AND c.Bit_Lo_Bo = 0)
  AND  NOT EXISTS (SELECT 1 FROM ModeloEstandarComponentes x
                   INNER JOIN Componentes c ON c.Codigo = x.CodigoComponente
                   WHERE x.IdModelo = mc.IdModelo AND c.Tipo = 6);
GO

-- ── 6) Reglas de compatibilidad configurables ────────────────
--  Sistema = 1 → regla programada: sólo se puede activar/desactivar, cambiar
--                el nivel (1 advierte, 2 bloquea) y ajustar Valor.
--  Sistema = 0 → regla propia: compara un dato de la pieza A con un dato de
--                la pieza B (Igual, Distinto, MenorOIgual, MayorOIgual,
--                Contiene). Si no se cumple, se informa con su Nivel.
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'ReglasCompatibilidad')
CREATE TABLE ReglasCompatibilidad (
    Id         INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ReglasCompatibilidad PRIMARY KEY,
    Codigo     NVARCHAR(50)  NOT NULL CONSTRAINT UX_ReglasCompatibilidad_Codigo UNIQUE,
    Nombre     NVARCHAR(150) NOT NULL,
    Sistema    BIT           NOT NULL CONSTRAINT DF_ReglasCompat_Sistema DEFAULT (0),
    Activa     BIT           NOT NULL CONSTRAINT DF_ReglasCompat_Activa  DEFAULT (1),
    Nivel      INT           NOT NULL CONSTRAINT DF_ReglasCompat_Nivel   DEFAULT (2),
    TipoA      INT           NULL,
    AtributoA  NVARCHAR(50)  NULL,
    Operador   NVARCHAR(20)  NULL,
    TipoB      INT           NULL,
    AtributoB  NVARCHAR(50)  NULL,
    Valor      DECIMAL(10,2) NULL,
    Mensaje    NVARCHAR(300) NULL,
    CONSTRAINT CK_ReglasCompat_Nivel CHECK (Nivel IN (1, 2))
);
GO

IF OBJECT_ID(N'dbo.sp_ReglasCompat_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ReglasCompat_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ReglasCompat_ObtenerTodas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Codigo, Nombre, Sistema, Activa, Nivel, TipoA, AtributoA, Operador, TipoB, AtributoB, Valor, Mensaje
    FROM   ReglasCompatibilidad
    ORDER  BY Sistema DESC, Id;
END
GO

IF OBJECT_ID(N'dbo.sp_ReglasCompat_Guardar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ReglasCompat_Guardar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ReglasCompat_Guardar
    @Id        INT,
    @Codigo    NVARCHAR(50)  = NULL,
    @Nombre    NVARCHAR(150),
    @Activa    BIT,
    @Nivel     INT,
    @TipoA     INT           = NULL,
    @AtributoA NVARCHAR(50)  = NULL,
    @Operador  NVARCHAR(20)  = NULL,
    @TipoB     INT           = NULL,
    @AtributoB NVARCHAR(50)  = NULL,
    @Valor     DECIMAL(10,2) = NULL,
    @Mensaje   NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @Id > 0 AND EXISTS (SELECT 1 FROM ReglasCompatibilidad WHERE Id = @Id AND Sistema = 1)
    BEGIN
        UPDATE ReglasCompatibilidad
        SET    Activa = @Activa, Nivel = @Nivel, Valor = @Valor
        WHERE  Id = @Id;
        SELECT @Id AS Id;
        RETURN;
    END

    IF @Id > 0
    BEGIN
        UPDATE ReglasCompatibilidad
        SET    Nombre = @Nombre, Activa = @Activa, Nivel = @Nivel, TipoA = @TipoA, AtributoA = @AtributoA,
               Operador = @Operador, TipoB = @TipoB, AtributoB = @AtributoB, Valor = @Valor, Mensaje = @Mensaje
        WHERE  Id = @Id AND Sistema = 0;
        SELECT @Id AS Id;
        RETURN;
    END

    INSERT INTO ReglasCompatibilidad (Codigo, Nombre, Sistema, Activa, Nivel, TipoA, AtributoA, Operador, TipoB, AtributoB, Valor, Mensaje)
    VALUES (ISNULL(@Codigo, CONVERT(NVARCHAR(50), NEWID())), @Nombre, 0, @Activa, @Nivel, @TipoA, @AtributoA,
            @Operador, @TipoB, @AtributoB, @Valor, @Mensaje);
    DECLARE @Nuevo INT = CAST(SCOPE_IDENTITY() AS INT);
    IF @Codigo IS NULL
        UPDATE ReglasCompatibilidad SET Codigo = N'REG-' + RIGHT(N'0000' + CAST(@Nuevo AS NVARCHAR(10)), 4) WHERE Id = @Nuevo;
    SELECT @Nuevo AS Id;
END
GO

IF OBJECT_ID(N'dbo.sp_ReglasCompat_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ReglasCompat_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ReglasCompat_Eliminar
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM ReglasCompatibilidad WHERE Id = @Id AND Sistema = 1)
        THROW 51020, 'Las reglas del sistema no se pueden eliminar: se pueden desactivar.', 1;
    DELETE FROM ReglasCompatibilidad WHERE Id = @Id;
END
GO

DECLARE @R TABLE (Codigo NVARCHAR(50), Nombre NVARCHAR(150), Nivel INT, Valor DECIMAL(10,2));
INSERT INTO @R VALUES
 (N'plataforma',          N'Procesador y placa madre de la misma marca',            2, NULL),
 (N'socket',              N'Procesador y placa madre con el mismo socket',          2, NULL),
 (N'oc_cpu',              N'Procesador desbloqueado en placa sin overclock',        1, NULL),
 (N'ddr',                 N'Memoria del tipo que usa la placa (DDR4/DDR5)',         2, NULL),
 (N'ram_tipos',           N'No mezclar tipos de memoria',                           2, NULL),
 (N'ram_mezcla',          N'Módulos de memoria iguales',                            1, NULL),
 (N'ram_oc',              N'Memoria más rápida que la placa (requiere overclock)',  1, NULL),
 (N'ram_slots',           N'Módulos de memoria dentro de las ranuras de la placa',  2, 4),
 (N'ram_max',             N'Memoria total dentro del máximo de la placa',           2, NULL),
 (N'formato',             N'Placa madre que entra en el gabinete',                  2, NULL),
 (N'cooler_socket',       N'Refrigeración compatible con el socket',                2, NULL),
 (N'cooler_tdp',          N'Refrigeración que soporta el TDP del procesador',       2, NULL),
 (N'fuente_insuficiente', N'Fuente que cubre el consumo',                           2, NULL),
 (N'fuente_limite',       N'Fuente con margen de seguridad',                        1, 30),
 (N'sin_video',           N'Salida de video (integrada o placa de video)',          2, NULL);

INSERT INTO ReglasCompatibilidad (Codigo, Nombre, Sistema, Activa, Nivel, Valor)
SELECT r.Codigo, r.Nombre, 1, 1, r.Nivel, r.Valor
FROM   @R r
WHERE  NOT EXISTS (SELECT 1 FROM ReglasCompatibilidad x WHERE x.Codigo = r.Codigo);
GO

--  Patente de la pantalla, asignada al rol Administrador.
IF NOT EXISTS (SELECT 1 FROM Patentes WHERE Id = 'GestionarCompatibilidad')
    INSERT INTO Patentes (Id, Descripcion) VALUES ('GestionarCompatibilidad', 'Gestionar reglas de compatibilidad');

DECLARE @IdRolAdmin NVARCHAR(450);
SELECT @IdRolAdmin = Id FROM Roles WHERE Descripcion = 'Administrador' OR Codigo = 'ADM';
IF @IdRolAdmin IS NOT NULL AND NOT EXISTS
    (SELECT 1 FROM RolPatentes WHERE IdRol = @IdRolAdmin AND IdPatente = 'GestionarCompatibilidad')
    INSERT INTO RolPatentes (IdRol, IdPatente) VALUES (@IdRolAdmin, 'GestionarCompatibilidad');
GO

-- ── 7) Dígito verificador ────────────────────────────────────
--  ModeloEstandarComponentes cambió de estructura; ComponenteEspecificaciones,
--  ReglasCompatibilidad, Patentes y RolPatentes cambiaron o pasan a ser tablas
--  protegidas: se vacía DV y el sistema recalcula la línea
--  base en el próximo ingreso.
IF OBJECT_ID('DV') IS NOT NULL
    DELETE FROM DV;
GO

PRINT '39_compatibilidad_componentes.sql aplicado.';
GO

-- ############################################################
-- ##  40_compras_pn2.sql
-- ############################################################
-- ============================================================
--  40_compras_pn2.sql
--  COMPRA DE INSUMOS (PN2): lo que faltaba del RFN2.
--
--    1. Orden de compra anulada o cerrada con faltante.
--         Estado 4 = Anulada            (no se adjudicó / el proveedor no la cumplió)
--         Estado 5 = CerradaConFaltante (llegó una parte y el resto no va a llegar)
--       Las dos liberan los componentes para volver a pedirlos y guardan el
--       motivo en OrdenesCompra.MotivoCierre.
--    2. Factura del proveedor en cada recepción (RFN2 paso 9): número y total
--       facturado, además del total esperado según la cotización.
--    3. Pagos al proveedor (RFN2 paso 10): tabla PagosProveedor.
--    4. Proveedores con estado Activo/Inactivo (baja lógica).
--    5. Reporte de Lista de Proveedores.
--    6. Patentes PagarProveedores y VerReporteProveedores.
--    7. Vacía la tabla DV (se recalcula sola en el próximo ingreso).
--
--  Es idempotente: se puede correr varias veces.
-- ============================================================

SET NOCOUNT ON;
GO

-- ── 1) Orden de compra: motivo de anulación / cierre ─────────
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('OrdenesCompra') AND name = 'MotivoCierre')
    ALTER TABLE OrdenesCompra ADD MotivoCierre NVARCHAR(300) NULL;
GO

IF OBJECT_ID(N'dbo.sp_OrdenesCompra_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_ObtenerTodas AS
BEGIN SET NOCOUNT ON;
    SELECT Id, NumeroCompra, FechaLimite, DniRepositor, Estado, FechaCierre, MotivoCierre
    FROM OrdenesCompra ORDER BY NumeroCompra DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_OrdenesCompra_Terminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_Terminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_Terminar
    @Id NVARCHAR(30), @Estado INT, @FechaCierre DATETIME, @Motivo NVARCHAR(300)
AS
BEGIN SET NOCOUNT ON;
    IF @Estado NOT IN (4, 5)
        THROW 51030, 'Estado de cierre inválido.', 1;
    UPDATE OrdenesCompra
    SET    Estado = @Estado, FechaCierre = @FechaCierre, MotivoCierre = @Motivo
    WHERE  Id = @Id;
END
GO

-- ── 2) Factura del proveedor en cada recepción ───────────────
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('FacturaCompra') AND name = 'NumeroFacturaProveedor')
    ALTER TABLE FacturaCompra ADD NumeroFacturaProveedor NVARCHAR(50) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('FacturaCompra') AND name = 'TotalFacturado')
    ALTER TABLE FacturaCompra ADD TotalFacturado DECIMAL(18,2) NULL;
GO

IF OBJECT_ID(N'dbo.sp_FacturaCompra_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_FacturaCompra_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_FacturaCompra_Agregar
    @NumeroFactura NVARCHAR(30), @IdOrdenCompra NVARCHAR(30), @FechaEmision DATETIME,
    @FechaEntrega DATETIME, @Total DECIMAL(18,2), @Observaciones NVARCHAR(1000),
    @NumeroFacturaProveedor NVARCHAR(50) = NULL, @TotalFacturado DECIMAL(18,2) = NULL
AS
BEGIN SET NOCOUNT ON;
    INSERT INTO FacturaCompra (NumeroFactura, IdOrdenCompra, FechaEmision, FechaEntrega, Total, Observaciones,
                               NumeroFacturaProveedor, TotalFacturado)
    VALUES (@NumeroFactura, @IdOrdenCompra, @FechaEmision, @FechaEntrega, @Total, @Observaciones,
            @NumeroFacturaProveedor, @TotalFacturado);
END
GO

IF OBJECT_ID(N'dbo.sp_FacturaCompra_ObtenerPorOrden', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_FacturaCompra_ObtenerPorOrden AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_FacturaCompra_ObtenerPorOrden
    @IdOrdenCompra NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT  f.NumeroFactura, f.IdOrdenCompra, f.FechaEmision, f.FechaEntrega, f.Total, f.Observaciones,
            f.NumeroFacturaProveedor, f.TotalFacturado
    FROM    FacturaCompra f
    WHERE   f.IdOrdenCompra = @IdOrdenCompra
    ORDER BY f.FechaEmision;
END
GO

-- ── 3) Pagos al proveedor ────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'PagosProveedor')
CREATE TABLE PagosProveedor (
    Numero        NVARCHAR(30)  NOT NULL CONSTRAINT PK_PagosProveedor PRIMARY KEY,   -- "PP-2026-0001"
    IdOrdenCompra NVARCHAR(30)  NOT NULL,
    Monto         DECIMAL(18,2) NOT NULL,
    FechaPago     DATE          NOT NULL,
    FormaPago     INT           NOT NULL CONSTRAINT DF_PP_Forma DEFAULT (1),   -- FormaPago06AV
    Referencia    NVARCHAR(100) NULL,
    DniUsuario    NVARCHAR(20)  NULL,
    FechaRegistro DATETIME      NOT NULL CONSTRAINT DF_PP_Registro DEFAULT (GETDATE()),
    CONSTRAINT FK_PP_OC      FOREIGN KEY (IdOrdenCompra) REFERENCES OrdenesCompra(Id),
    CONSTRAINT FK_PP_Usuario FOREIGN KEY (DniUsuario)    REFERENCES Usuarios(Dni),
    CONSTRAINT CK_PP_Monto   CHECK (Monto > 0)
);
GO

IF OBJECT_ID(N'dbo.sp_PagosProveedor_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_PagosProveedor_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_PagosProveedor_Agregar
    @Numero NVARCHAR(30), @IdOrdenCompra NVARCHAR(30), @Monto DECIMAL(18,2), @FechaPago DATE,
    @FormaPago INT, @Referencia NVARCHAR(100), @DniUsuario NVARCHAR(20)
AS
BEGIN SET NOCOUNT ON;
    INSERT INTO PagosProveedor (Numero, IdOrdenCompra, Monto, FechaPago, FormaPago, Referencia, DniUsuario)
    VALUES (@Numero, @IdOrdenCompra, @Monto, @FechaPago, @FormaPago, NULLIF(@Referencia, N''), @DniUsuario);
END
GO

IF OBJECT_ID(N'dbo.sp_PagosProveedor_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_PagosProveedor_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_PagosProveedor_ObtenerTodos
AS
BEGIN SET NOCOUNT ON;
    SELECT Numero, IdOrdenCompra, Monto, FechaPago, FormaPago, Referencia, DniUsuario, FechaRegistro
    FROM   PagosProveedor
    ORDER  BY FechaPago, FechaRegistro;
END
GO

-- ── 4) Proveedores activos / inactivos ───────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Proveedores') AND name = 'Activo')
    ALTER TABLE Proveedores ADD Activo BIT NOT NULL CONSTRAINT DF_Proveedores_Activo DEFAULT (1);
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_ObtenerTodos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_ObtenerTodos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Cuit, Email, Telefono, Direccion, Activo FROM Proveedores ORDER BY Nombre;
END
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_ObtenerPorId', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_ObtenerPorId AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_ObtenerPorId
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Cuit, Email, Telefono, Direccion, Activo FROM Proveedores WHERE Id = @Id;
END
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_ObtenerPorCuit', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_ObtenerPorCuit AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_ObtenerPorCuit
    @Cuit NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Cuit, Email, Telefono, Direccion, Activo FROM Proveedores WHERE Cuit = @Cuit;
END
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_Agregar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_Agregar
    @Nombre NVARCHAR(150), @Cuit NVARCHAR(20), @Email NVARCHAR(150),
    @Telefono NVARCHAR(50), @Direccion NVARCHAR(200), @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Proveedores (Nombre, Cuit, Email, Telefono, Direccion, Activo)
    VALUES (@Nombre, @Cuit, @Email, @Telefono, @Direccion, ISNULL(@Activo, 1));
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS NuevoId;
END
GO

IF OBJECT_ID(N'dbo.sp_Proveedores_Modificar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_Modificar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_Modificar
    @Id INT, @Nombre NVARCHAR(150), @Cuit NVARCHAR(20), @Email NVARCHAR(150),
    @Telefono NVARCHAR(50), @Direccion NVARCHAR(200), @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Proveedores
    SET Nombre = @Nombre, Cuit = @Cuit, Email = @Email,
        Telefono = @Telefono, Direccion = @Direccion, Activo = ISNULL(@Activo, 1)
    WHERE Id = @Id;
END
GO

--  Un proveedor que ya cotizó no se borra: queda inactivo (baja lógica) para
--  no perder el historial de compras. Devuelve 'E' si se eliminó o 'B' si
--  quedó dado de baja.
IF OBJECT_ID(N'dbo.sp_Proveedores_Eliminar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Proveedores_Eliminar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Proveedores_Eliminar
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM PedidosCotizacion WHERE IdProveedor = @Id)
    BEGIN
        UPDATE Proveedores SET Activo = 0 WHERE Id = @Id;
        SELECT 'B' AS Resultado;
        RETURN;
    END
    DELETE FROM Proveedores WHERE Id = @Id;
    SELECT 'E' AS Resultado;
END
GO

-- ── 5) Reporte de Lista de Proveedores ───────────────────────
IF OBJECT_ID(N'dbo.sp_ReporteProveedores', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ReporteProveedores AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ReporteProveedores
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.Id, p.Nombre, p.Cuit, p.Email, p.Telefono, p.Direccion, p.Activo,
           (SELECT COUNT(*) FROM PedidosCotizacion c WHERE c.IdProveedor = p.Id)                       AS Cotizaciones,
           (SELECT COUNT(DISTINCT c.IdOrdenCompra) FROM PedidosCotizacion c
             WHERE c.IdProveedor = p.Id AND c.Estado = 1)                                               AS OrdenesCompra,
           (SELECT ISNULL(SUM(ISNULL(f.TotalFacturado, f.Total)), 0)
              FROM FacturaCompra f
             WHERE f.IdOrdenCompra IN (SELECT c.IdOrdenCompra FROM PedidosCotizacion c
                                        WHERE c.IdProveedor = p.Id AND c.Estado = 1))                   AS TotalComprado,
           (SELECT MAX(c.FechaEmision) FROM PedidosCotizacion c WHERE c.IdProveedor = p.Id AND c.Estado = 1) AS UltimaCompra
    FROM   Proveedores p
    ORDER  BY p.Nombre;
END
GO

--  Tipos de componente que cotizó cada proveedor (para "Tipo de componentes que provee").
IF OBJECT_ID(N'dbo.sp_ReporteProveedores_Tipos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ReporteProveedores_Tipos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_ReporteProveedores_Tipos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT DISTINCT c.IdProveedor, comp.Tipo
    FROM   PedidosCotizacion c
           JOIN OrdenCompraDetalle d ON d.IdOrdenCompra = c.IdOrdenCompra
           JOIN Componentes comp     ON comp.Codigo     = d.CodigoComponente;
END
GO

-- ── 6) Patentes nuevas ───────────────────────────────────────
DECLARE @P TABLE (Id NVARCHAR(450), Descripcion NVARCHAR(200));
INSERT INTO @P VALUES
    ('PagarProveedores',      'Registrar pagos a proveedores'),
    ('VerReporteProveedores', 'Ver el reporte de lista de proveedores');

INSERT INTO Patentes (Id, Descripcion)
SELECT p.Id, p.Descripcion FROM @P p WHERE NOT EXISTS (SELECT 1 FROM Patentes x WHERE x.Id = p.Id);

DECLARE @Asignar TABLE (IdRol NVARCHAR(450), IdPatente NVARCHAR(450));
INSERT INTO @Asignar (IdRol, IdPatente)
SELECT r.Id, p.Id FROM Roles r CROSS JOIN @P p WHERE r.Descripcion = 'Administrador' OR r.Codigo = 'ADM';
INSERT INTO @Asignar (IdRol, IdPatente)
SELECT r.Id, v.IdPatente
FROM   Roles r
       JOIN (VALUES (N'Repositor', N'PagarProveedores'), (N'Repositor', N'VerReporteProveedores'),
                    (N'GerenteCompras', N'VerReporteProveedores')) v(IdRol, IdPatente) ON v.IdRol = r.Id;

INSERT INTO RolPatentes (IdRol, IdPatente)
SELECT DISTINCT a.IdRol, a.IdPatente
FROM   @Asignar a
WHERE  NOT EXISTS (SELECT 1 FROM RolPatentes rp WHERE rp.IdRol = a.IdRol AND rp.IdPatente = a.IdPatente);
GO

-- ── 7) Dígito verificador ────────────────────────────────────
--  OrdenesCompra y Proveedores cambiaron de estructura, PagosProveedor pasa a
--  ser tabla protegida y se agregaron patentes: se vacía DV y el sistema
--  recalcula la línea base en el próximo ingreso.
IF OBJECT_ID('DV') IS NOT NULL
    DELETE FROM DV;
GO

PRINT '40_compras_pn2.sql aplicado. Cerrá sesión y volvé a entrar para tomar las patentes nuevas.';
GO

-- ############################################################
-- ##  41_notificaciones.sql
-- ############################################################
-- ============================================================
--  41_notificaciones.sql
--  NOTIFICACIONES: avisos que nacen de acciones del sistema
--  (venta señada, control de calidad rechazado, cotización
--  recibida, mercadería recibida...) o de situaciones detectadas
--  una sola vez (atrasos, stock bajo).
--
--    Notificaciones        el evento, dirigido a una patente
--                          (Patente = Patentes.Id; NULL = todos).
--    NotificacionesLeidas  qué usuario la marcó como leída.
--
--  La aplicación crea las mismas tablas si no existen; este
--  script queda para instalar la base completa a mano.
--  No son tablas protegidas por DV (igual que Bitacora).
--
--  Es idempotente: se puede correr varias veces.
-- ============================================================

SET NOCOUNT ON;
GO

IF OBJECT_ID('Notificaciones') IS NULL
CREATE TABLE Notificaciones (
    Id         INT IDENTITY(1,1) PRIMARY KEY,
    Fecha      DATETIME      NOT NULL DEFAULT GETDATE(),
    Tipo       INT           NOT NULL,
    Datos      NVARCHAR(400) NULL,
    Patente    NVARCHAR(100) NULL,
    Destino    NVARCHAR(80)  NULL,
    ClaveUnica NVARCHAR(150) NULL,
    DniOrigen  NVARCHAR(20)  NULL
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_Notificaciones_ClaveUnica')
    CREATE UNIQUE INDEX UX_Notificaciones_ClaveUnica ON Notificaciones(ClaveUnica) WHERE ClaveUnica IS NOT NULL;
GO

IF OBJECT_ID('NotificacionesLeidas') IS NULL
CREATE TABLE NotificacionesLeidas (
    IdNotificacion INT          NOT NULL REFERENCES Notificaciones(Id) ON DELETE CASCADE,
    Dni            NVARCHAR(20) NOT NULL,
    FechaLectura   DATETIME     NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY (IdNotificacion, Dni)
);
GO

-- ############################################################
-- ##  42_reporte_combos_stock_parado.sql
-- ############################################################
-- ============================================================
--  42_reporte_combos_stock_parado.sql
--  REPORTE INTELIGENTE: Combos y ofertas por stock inmovilizado.
--
--  sp_Reporte_StockParado devuelve, por cada componente vigente (con o
--  sin stock libre: la demanda por tipo se mide sobre todos), los datos
--  de rotación que la BLL usa para detectar el stock parado y armar los
--  combos:
--    FechaAlta            registro más viejo en Componentes_C (la bitácora guarda
--                         solo vigente + anterior: es aproximada, último recurso).
--    UltimoIngreso        última recepción de mercadería (FacturaCompra).
--    UltimaVenta          última venta no anulada que lo incluye.
--    VendidasVentana      unidades vendidas en los últimos @DiasVentana días.
--    VendidasTotal        unidades vendidas en toda la historia.
--    CostoUltimaCompra    precio unitario de la última cotización aprobada
--                         (NULL si nunca se compró con precio por ítem).
--  Las ventas anuladas (Estado = 4) no cuentan como rotación.
--
--  Solo lectura: no modifica tablas protegidas, no hace falta recalcular DV.
--  Requiere 21, 25, 26, 29 y 38. Idempotente.
-- ============================================================

IF OBJECT_ID(N'dbo.sp_Reporte_StockParado', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Reporte_StockParado AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Reporte_StockParado
    @DiasVentana INT = 90
AS
BEGIN
    SET NOCOUNT ON;

    IF @DiasVentana IS NULL OR @DiasVentana < 1 SET @DiasVentana = 90;
    DECLARE @Desde DATETIME = DATEADD(DAY, -@DiasVentana, CAST(GETDATE() AS DATE));

    ;WITH Vendidas AS (
        SELECT cc.CodigoComponente,
               MAX(v.FechaVenta)                                             AS UltimaVenta,
               SUM(cc.Cantidad)                                              AS VendidasTotal,
               SUM(CASE WHEN v.FechaVenta >= @Desde THEN cc.Cantidad ELSE 0 END) AS VendidasVentana
        FROM   Ventas v
        JOIN   ComputadoraComponentes cc ON cc.IdComputadora = v.IdComputadora
        WHERE  v.Estado <> 4
        GROUP BY cc.CodigoComponente
    ),
    Ingresos AS (
        SELECT d.CodigoComponente, MAX(f.FechaEntrega) AS UltimoIngreso
        FROM   FacturaCompraDetalle d
        JOIN   FacturaCompra f ON f.NumeroFactura = d.NumeroFactura
        GROUP BY d.CodigoComponente
    ),
    Altas AS (
        SELECT CodigoComponente, MIN(Fecha) AS FechaAlta
        FROM   Componentes_C
        GROUP BY CodigoComponente
    ),
    Costos AS (
        SELECT d.CodigoComponente, d.PrecioUnitario,
               ROW_NUMBER() OVER (PARTITION BY d.CodigoComponente ORDER BY p.FechaEmision DESC) AS n
        FROM   PedidoCotizacionDetalle d
        JOIN   PedidosCotizacion p ON p.Numero = d.NumeroCotizacion
        WHERE  p.Estado = 1
    )
    SELECT c.Codigo, c.Descripcion, c.Tipo, c.Marca, c.Modelo, c.PrecioUnitario,
           c.Stock, c.StockReservado,
           a.FechaAlta,
           i.UltimoIngreso,
           v.UltimaVenta,
           ISNULL(v.VendidasVentana, 0) AS VendidasVentana,
           ISNULL(v.VendidasTotal, 0)   AS VendidasTotal,
           k.PrecioUnitario             AS CostoUltimaCompra
    FROM   Componentes c
    LEFT JOIN Vendidas v ON v.CodigoComponente = c.Codigo
    LEFT JOIN Ingresos i ON i.CodigoComponente = c.Codigo
    LEFT JOIN Altas    a ON a.CodigoComponente = c.Codigo
    LEFT JOIN Costos   k ON k.CodigoComponente = c.Codigo AND k.n = 1
    WHERE  c.Bit_Lo_Bo = 0
    ORDER BY c.Codigo;
END
GO

-- Pares de componentes que ya se vendieron juntos (misma computadora):
-- la BLL lo usa para subir la probabilidad de venta de un combo.
IF OBJECT_ID(N'dbo.sp_Reporte_ComponentesVendidosJuntos', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Reporte_ComponentesVendidosJuntos AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Reporte_ComponentesVendidosJuntos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT a.CodigoComponente AS CodigoA, b.CodigoComponente AS CodigoB, COUNT(*) AS Veces
    FROM   Ventas v
    JOIN   ComputadoraComponentes a ON a.IdComputadora = v.IdComputadora
    JOIN   ComputadoraComponentes b ON b.IdComputadora = v.IdComputadora
                                   AND a.CodigoComponente < b.CodigoComponente
    WHERE  v.Estado <> 4
    GROUP BY a.CodigoComponente, b.CodigoComponente;
END
GO

PRINT '42_reporte_combos_stock_parado.sql aplicado.';
GO

-- ############################################################
-- ##  43_limpiar_patentes_repetidas.sql
-- ############################################################
-- ============================================================
--  43_limpiar_patentes_repetidas.sql
--  Quita las patentes REPETIDAS dentro de un mismo rol o familia.
--
--  El sistema no permite que una patente esté dos veces en el mismo rol
--  (patrón Composite): si un rol tiene una patente asignada en forma directa
--  y además la recibe por una de sus familias, al iniciar sesión aparecía
--  "No se puede agregar: la patente ... ya está contenida en este rol".
--
--  Este script borra solo la asignación DIRECTA sobrante:
--    · RolPatentes      cuando la patente ya llega por las familias del rol.
--    · FamiliaPatentes  cuando la patente ya llega por las subfamilias.
--  Ningún rol ni familia pierde permisos: siguen teniendo la patente por la familia.
--
--  Es idempotente: se puede ejecutar todas las veces que haga falta.
--  Si la base ya tenía dígitos verificadores calculados, después de correrlo
--  el sistema puede avisar "Inconsistencia de datos" al ingresar: elegí
--  "Recalcular el DV" (el cambio es legítimo).
-- ============================================================

SET NOCOUNT ON;

BEGIN TRANSACTION;
BEGIN TRY

    -- ── 1. Patentes que cada rol recibe por sus familias (con subfamilias) ──
    DECLARE @PorFamiliaDeRol TABLE (IdRol NVARCHAR(450), IdPatente NVARCHAR(100), PRIMARY KEY (IdRol, IdPatente));
    ;WITH Arbol AS (
        SELECT rf.IdRol, rf.IdFamilia FROM RolFamilias rf
        UNION ALL
        SELECT a.IdRol, ff.IdHijo FROM FamiliaFamilias ff INNER JOIN Arbol a ON ff.IdPadre = a.IdFamilia
    )
    INSERT INTO @PorFamiliaDeRol (IdRol, IdPatente)
    SELECT DISTINCT a.IdRol, fp.IdPatente
    FROM   Arbol a INNER JOIN FamiliaPatentes fp ON fp.IdFamilia = a.IdFamilia
    OPTION (MAXRECURSION 100);

    DELETE rp
    FROM   RolPatentes rp
    INNER JOIN @PorFamiliaDeRol x ON x.IdRol = rp.IdRol AND x.IdPatente = rp.IdPatente;
    DECLARE @BorradasRol INT = @@ROWCOUNT;

    -- ── 2. Patentes que cada familia recibe por sus subfamilias ─────────────
    DECLARE @PorSubfamilia TABLE (IdFamilia NVARCHAR(450), IdPatente NVARCHAR(100), PRIMARY KEY (IdFamilia, IdPatente));
    ;WITH Arbol AS (
        SELECT ff.IdPadre AS IdRaiz, ff.IdHijo AS IdFamilia FROM FamiliaFamilias ff
        UNION ALL
        SELECT a.IdRaiz, ff.IdHijo FROM FamiliaFamilias ff INNER JOIN Arbol a ON ff.IdPadre = a.IdFamilia
    )
    INSERT INTO @PorSubfamilia (IdFamilia, IdPatente)
    SELECT DISTINCT a.IdRaiz, fp.IdPatente
    FROM   Arbol a INNER JOIN FamiliaPatentes fp ON fp.IdFamilia = a.IdFamilia
    OPTION (MAXRECURSION 100);

    DELETE fp
    FROM   FamiliaPatentes fp
    INNER JOIN @PorSubfamilia x ON x.IdFamilia = fp.IdFamilia AND x.IdPatente = fp.IdPatente;
    DECLARE @BorradasFamilia INT = @@ROWCOUNT;

    COMMIT TRANSACTION;

    PRINT 'Limpieza de patentes repetidas completada.';
    PRINT '  Asignaciones directas quitadas de roles:    ' + CAST(@BorradasRol AS VARCHAR(10));
    PRINT '  Asignaciones directas quitadas de familias: ' + CAST(@BorradasFamilia AS VARCHAR(10));

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    DECLARE @Msg NVARCHAR(4000) = ERROR_MESSAGE();
    RAISERROR('Error limpiando patentes repetidas: %s', 16, 1, @Msg);
END CATCH
GO

-- ############################################################
-- ##  44_pn2_cotizacion_antes_de_oc.sql
-- ############################################################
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
--    · OrdenesCompra gana IdProveedor.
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

-- ── 3) OrdenesCompra.IdProveedor ─────────────────────────────────────────────
IF COL_LENGTH('OrdenesCompra', 'IdProveedor') IS NULL
BEGIN
    ALTER TABLE OrdenesCompra ADD IdProveedor INT NULL;
    INSERT INTO #Cambio44 VALUES ('OrdenesCompra.IdProveedor');
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_OC_Proveedor')
    ALTER TABLE OrdenesCompra ADD CONSTRAINT FK_OC_Proveedor
        FOREIGN KEY (IdProveedor) REFERENCES Proveedores(Id);
GO

-- Órdenes anteriores: el proveedor es el de su cotización aprobada.
IF EXISTS (SELECT 1 FROM #Cambio44 WHERE Que = 'OrdenesCompra.IdProveedor')
    UPDATE oc
    SET    oc.IdProveedor = c.IdProveedor
    FROM   OrdenesCompra oc
           CROSS APPLY (SELECT TOP 1 x.IdProveedor
                        FROM   PedidosCotizacion x
                        WHERE  x.IdOrdenCompra = oc.Id AND x.Estado = 1 /*Aprobado*/
                        ORDER  BY x.FechaEmision DESC) c
    WHERE  oc.IdProveedor IS NULL;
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
IF OBJECT_ID(N'dbo.sp_Cotizacion_Registrar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Cotizacion_Registrar AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Cotizacion_Registrar
    @Numero       NVARCHAR(30),
    @IdProveedor    INT,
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

    INSERT INTO PedidosCotizacion (Numero, IdOrdenCompra, IdProveedor, Estado, Costo, Condiciones,
                                   FechaLimite, DniRepositor)
    SELECT @Numero, NULL, @IdProveedor, 0 /*PorAprobar*/, SUM(ROUND(Cantidad * Precio, 2)), @Condiciones,
           @FechaLimite, @DniRepositor
    FROM   @Lineas;

    INSERT INTO PedidoCotizacionDetalle (NumeroCotizacion, CodigoComponente, Cantidad, PrecioUnitario)
    SELECT @Numero, Codigo, Cantidad, Precio FROM @Lineas;

    COMMIT TRANSACTION;
END
GO

-- Próximo número de OC libre (la secuencia puede haber quedado detrás de un
-- número cargado a mano o restaurado).
IF OBJECT_ID(N'dbo.sp_OrdenesCompra_SiguienteNumero', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_SiguienteNumero AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_SiguienteNumero @NumeroCompra INT OUTPUT AS
BEGIN
    SET NOCOUNT ON;
    SET @NumeroCompra = NEXT VALUE FOR Seq_NumeroCompra;
    WHILE EXISTS (SELECT 1 FROM OrdenesCompra WHERE NumeroCompra = @NumeroCompra)
        SET @NumeroCompra = NEXT VALUE FOR Seq_NumeroCompra;
END
GO

-- Circuito anterior (orden sin cotización previa). Se mantiene por compatibilidad.
IF OBJECT_ID(N'dbo.sp_OrdenesCompra_Agregar', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_Agregar AS RETURN 0');
GO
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
IF OBJECT_ID(N'dbo.sp_OrdenesCompra_RegistrarDesdeCotizacion', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_RegistrarDesdeCotizacion AS RETURN 0');
GO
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

    DECLARE @Estado INT, @IdOc NVARCHAR(30), @IdProveedor INT, @DniRepositor NVARCHAR(20);
    SELECT @Estado = Estado, @IdOc = IdOrdenCompra, @IdProveedor = IdProveedor, @DniRepositor = DniRepositor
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

    INSERT INTO OrdenesCompra (Id, NumeroCompra, FechaLimite, DniRepositor, Estado, IdProveedor)
    VALUES (@Id, @NumeroCompra, @FechaLimite, @DniRepositor, 1 /*Enviada*/, @IdProveedor);

    INSERT INTO OrdenCompraDetalle (IdOrdenCompra, CodigoComponente, Cantidad)
    SELECT @Id, CodigoComponente, Cantidad
    FROM   PedidoCotizacionDetalle
    WHERE  NumeroCotizacion = @NumeroCotizacion;

    UPDATE PedidosCotizacion SET IdOrdenCompra = @Id WHERE Numero = @NumeroCotizacion;

    COMMIT TRANSACTION;
END
GO

IF OBJECT_ID(N'dbo.sp_OrdenesCompra_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_OrdenesCompra_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_OrdenesCompra_ObtenerTodas AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, NumeroCompra, FechaLimite, DniRepositor, Estado, FechaCierre, MotivoCierre, IdProveedor
    FROM   OrdenesCompra
    ORDER  BY NumeroCompra DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_Cotizacion_ObtenerTodas', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Cotizacion_ObtenerTodas AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Cotizacion_ObtenerTodas AS
BEGIN
    SET NOCOUNT ON;
    SELECT Numero, IdOrdenCompra, IdProveedor, Estado, Costo, Condiciones, FechaEmision,
           DniGerenteAprobador, FechaLimite, DniRepositor
    FROM   PedidosCotizacion
    ORDER  BY FechaEmision DESC;
END
GO

IF OBJECT_ID(N'dbo.sp_Cotizacion_ObtenerPorOrden', N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_Cotizacion_ObtenerPorOrden AS RETURN 0');
GO
CREATE OR ALTER PROCEDURE sp_Cotizacion_ObtenerPorOrden @IdOrdenCompra NVARCHAR(30) AS
BEGIN
    SET NOCOUNT ON;
    SELECT Numero, IdOrdenCompra, IdProveedor, Estado, Costo, Condiciones, FechaEmision,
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
