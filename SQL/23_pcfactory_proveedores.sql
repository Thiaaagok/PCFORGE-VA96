-- ============================================================
--  23_pcfactory_proveedores.sql
--  Tabla Proveedores (PC Factory) + procedimientos ABM.
--  Clave primaria NATURAL: el CUIT del proveedor (no hay Id autonumerico).
--  El CUIT no se modifica una vez registrado.
-- ============================================================

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Proveedores')
CREATE TABLE Proveedores (
    Cuit      NVARCHAR(20)  NOT NULL PRIMARY KEY,
    Nombre    NVARCHAR(150) NOT NULL,
    Email     NVARCHAR(150) NULL,
    Telefono  NVARCHAR(50)  NULL,
    Direccion NVARCHAR(200) NULL
);
GO

CREATE OR ALTER PROCEDURE sp_Proveedores_ObtenerTodos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Nombre, Cuit, Email, Telefono, Direccion FROM Proveedores ORDER BY Nombre;
END
GO

CREATE OR ALTER PROCEDURE sp_Proveedores_ObtenerPorCuit
    @Cuit NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Nombre, Cuit, Email, Telefono, Direccion FROM Proveedores WHERE Cuit = @Cuit;
END
GO

CREATE OR ALTER PROCEDURE sp_Proveedores_Agregar
    @Nombre NVARCHAR(150), @Cuit NVARCHAR(20), @Email NVARCHAR(150),
    @Telefono NVARCHAR(50), @Direccion NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Proveedores (Cuit, Nombre, Email, Telefono, Direccion)
    VALUES (@Cuit, @Nombre, @Email, @Telefono, @Direccion);
END
GO

CREATE OR ALTER PROCEDURE sp_Proveedores_Modificar
    @Cuit NVARCHAR(20), @Nombre NVARCHAR(150), @Email NVARCHAR(150),
    @Telefono NVARCHAR(50), @Direccion NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Proveedores
    SET Nombre = @Nombre, Email = @Email,
        Telefono = @Telefono, Direccion = @Direccion
    WHERE Cuit = @Cuit;
END
GO

CREATE OR ALTER PROCEDURE sp_Proveedores_Eliminar
    @Cuit NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Proveedores WHERE Cuit = @Cuit;
END
GO

PRINT 'Tabla Proveedores y procedimientos ABM creados/actualizados.';
GO
