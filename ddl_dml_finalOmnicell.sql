-- Desconectarse de la base de datos
ALTER DATABASE LabOmnicell SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO
-- Eliminar la base de datos
DROP DATABASE LabOmnicell;
GO
ALTER DATABASE LabOmnicell SET ONLINE;
-- Eliminar el inicio de sesión del servidor
DROP LOGIN usromnicell;
GO

USE LabOmnicell;
GO

-- DDL
CREATE DATABASE LabOmnicell
GO
USE master
GO
CREATE LOGIN usromnicell WITH PASSWORD=N'123456',
    DEFAULT_DATABASE=LabOmnicell,
    CHECK_EXPIRATION=OFF,
    CHECK_POLICY=ON
GO
USE LabOmnicell
GO
CREATE USER usromnicell FOR LOGIN usromnicell
GO
ALTER ROLE [db_owner] ADD MEMBER usromnicell
GO

-- El login puede quedar con idioma espanol (dmy): fijar el orden de las fechas antes de cargar los datos.
-- Sin esto, AAAA-MM-DD hh:mm:ss se lee como dia primero y SQL Server responde error 242 (fuera de intervalo).
SET DATEFORMAT ymd;
GO

DROP TABLE IF EXISTS VentaDetalle;
DROP TABLE IF EXISTS Venta;
DROP TABLE IF EXISTS Cliente;
DROP TABLE IF EXISTS Inventario;
DROP TABLE IF EXISTS CompraDetalle;
DROP TABLE IF EXISTS Compra;
DROP TABLE IF EXISTS Proveedor;
DROP TABLE IF EXISTS Compatibilidad;
DROP TABLE IF EXISTS Pantalla;
DROP TABLE IF EXISTS Calidad;
DROP TABLE IF EXISTS Tecnologia;
DROP TABLE IF EXISTS Modelo;
DROP TABLE IF EXISTS Marca;
DROP TABLE IF EXISTS Usuario;
DROP TABLE IF EXISTS Rol;
DROP TABLE IF EXISTS Empleado;
DROP TABLE IF EXISTS Sucursal;

CREATE TABLE Sucursal (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    nombre VARCHAR(80) NOT NULL,
    ciudad VARCHAR(50) NOT NULL,
    direccion VARCHAR(150) NOT NULL,
    telefono VARCHAR(20) NOT NULL
);

CREATE TABLE Empleado (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    idSucursal INT NOT NULL,
    nombres VARCHAR(50) NOT NULL,
    primerApellido VARCHAR(30) NOT NULL,
    segundoApellido VARCHAR(30) NULL,
    ci VARCHAR(15) NOT NULL UNIQUE,
    celular BIGINT NOT NULL,
    direccion VARCHAR(150) NOT NULL,
    cargo VARCHAR(50) NOT NULL,
    CONSTRAINT fk_Empleado_Sucursal FOREIGN KEY (idSucursal) REFERENCES Sucursal(id)
);

CREATE TABLE Rol (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    nombre VARCHAR(50) NOT NULL UNIQUE,
    descripcion VARCHAR(150) NULL
);

CREATE TABLE Usuario (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    idEmpleado INT NOT NULL,
    idRol INT NOT NULL,
    nombreUsuario VARCHAR(20) NOT NULL UNIQUE,
    clave VARCHAR(100) NOT NULL,
    CONSTRAINT fk_Usuario_Empleado FOREIGN KEY (idEmpleado) REFERENCES Empleado(id),
    CONSTRAINT fk_Usuario_Rol FOREIGN KEY (idRol) REFERENCES Rol(id)
);

CREATE TABLE Marca (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    nombre VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE Modelo (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    idMarca INT NOT NULL,
    nombre VARCHAR(60) NOT NULL,
    CONSTRAINT fk_Modelo_Marca FOREIGN KEY (idMarca) REFERENCES Marca(id)
);

CREATE TABLE Calidad (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    nombre VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE Tecnologia (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    nombre VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE Pantalla (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    sku VARCHAR(30) NOT NULL UNIQUE,
    descripcion VARCHAR(150) NOT NULL,
    idCalidad INT NOT NULL,
    precioVenta DECIMAL(10,2) NOT NULL CHECK(precioVenta > 0),
    stockTotal DECIMAL(10,2) NOT NULL DEFAULT 0,
    idTecnologia INT NULL,
    CONSTRAINT fk_Pantalla_Calidad FOREIGN KEY (idCalidad) REFERENCES Calidad(id),
    CONSTRAINT fk_Pantalla_Tecnologia FOREIGN KEY (idTecnologia) REFERENCES Tecnologia(id)
);

CREATE TABLE Compatibilidad (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    idPantalla INT NOT NULL,
    idModelo INT NOT NULL,
    CONSTRAINT fk_Compatibilidad_Pantalla FOREIGN KEY (idPantalla) REFERENCES Pantalla(id),
    CONSTRAINT fk_Compatibilidad_Modelo FOREIGN KEY (idModelo) REFERENCES Modelo(id)
);

CREATE TABLE Proveedor (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    razonSocial VARCHAR(100) NOT NULL,
    pais VARCHAR(50) NOT NULL,
    contactoPersona VARCHAR(60) NOT NULL,
    telefono VARCHAR(25) NOT NULL
);

CREATE TABLE Compra (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    idProveedor INT NOT NULL,
    idEmpleado INT NOT NULL,
    fechaCompra DATE NOT NULL,
    factura VARCHAR(30) NOT NULL,
    costoTotal DECIMAL(10,2) NOT NULL CHECK(costoTotal >= 0),
    CONSTRAINT fk_Compra_Proveedor FOREIGN KEY (idProveedor) REFERENCES Proveedor(id),
    CONSTRAINT fk_Compra_Empleado FOREIGN KEY (idEmpleado) REFERENCES Empleado(id)
);

CREATE TABLE CompraDetalle (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    idCompra INT NOT NULL,
    idPantalla INT NOT NULL,
    cantidad DECIMAL(10,2) NOT NULL CHECK(cantidad > 0),
    costoUnitario DECIMAL(10,2) NOT NULL CHECK(costoUnitario > 0),
    subtotal DECIMAL(10,2) NOT NULL CHECK(subtotal > 0),
    CONSTRAINT fk_CompraDetalle_Compra FOREIGN KEY (idCompra) REFERENCES Compra(id),
    CONSTRAINT fk_CompraDetalle_Pantalla FOREIGN KEY (idPantalla) REFERENCES Pantalla(id)
);

CREATE TABLE Inventario (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    idSucursal INT NOT NULL,
    idPantalla INT NOT NULL,
    stockActual DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK(stockActual >= 0),
    stockMinimo DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK(stockMinimo >= 0),
    CONSTRAINT fk_Inventario_Sucursal FOREIGN KEY (idSucursal) REFERENCES Sucursal(id),
    CONSTRAINT fk_Inventario_Pantalla FOREIGN KEY (idPantalla) REFERENCES Pantalla(id)
);

CREATE TABLE Cliente (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    nitCi VARCHAR(20) NOT NULL UNIQUE,
    nombres VARCHAR(50) NULL,
    primerApellido VARCHAR(30) NULL,
    segundoApellido VARCHAR(30) NULL,
    razonSocial VARCHAR(150) NULL,
    telefono VARCHAR(20) NOT NULL,
    direccion VARCHAR(150) NULL,
    tipoCliente VARCHAR(30) NOT NULL
);

CREATE TABLE Venta (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    idCliente INT NOT NULL,
    idEmpleado INT NOT NULL,
    idSucursal INT NOT NULL,
    fechaVenta DATE NOT NULL,
    tipoPago VARCHAR(30) NOT NULL, 
    montoTotal DECIMAL(10,2) NOT NULL CHECK(montoTotal > 0),
    CONSTRAINT fk_Venta_Cliente FOREIGN KEY (idCliente) REFERENCES Cliente(id),
    CONSTRAINT fk_Venta_Empleado FOREIGN KEY (idEmpleado) REFERENCES Empleado(id),
    CONSTRAINT fk_Venta_Sucursal FOREIGN KEY (idSucursal) REFERENCES Sucursal(id)
);

CREATE TABLE VentaDetalle (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    idVenta INT NOT NULL,
    idPantalla INT NOT NULL,
    cantidad DECIMAL(10,2) NOT NULL CHECK(cantidad > 0),
    precioUnitario DECIMAL(10,2) NOT NULL CHECK(precioUnitario > 0),
    subtotal DECIMAL(10,2) NOT NULL CHECK(subtotal > 0),
    observacionGarantia VARCHAR(150) NULL, 
    CONSTRAINT fk_VentaDetalle_Venta FOREIGN KEY (idVenta) REFERENCES Venta(id),
    CONSTRAINT fk_VentaDetalle_Pantalla FOREIGN KEY (idPantalla) REFERENCES Pantalla(id)
);
GO

ALTER TABLE Empleado ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Rol ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Usuario ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Marca ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Modelo ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Calidad ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Pantalla ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Compatibilidad ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Proveedor ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Compra ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE CompraDetalle ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Sucursal ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Inventario ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Cliente ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE Venta ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE VentaDetalle ADD usuarioRegistro VARCHAR(50) NOT NULL DEFAULT SUSER_NAME(), fechaRegistro DATETIME NOT NULL DEFAULT GETDATE(), estado SMALLINT NOT NULL DEFAULT 1;

GO
DROP PROC IF EXISTS paPantallaListar;
GO
CREATE PROC paPantallaListar @parametro VARCHAR(50) AS
  SELECT p.id, p.sku, p.descripcion, c.nombre AS calidad, p.precioVenta, p.stockTotal
  FROM Pantalla p
  INNER JOIN Calidad c ON p.idCalidad = c.id
  WHERE p.estado = 1 AND (p.sku + p.descripcion + c.nombre LIKE '%' + REPLACE(@parametro, ' ', '%') + '%')
  ORDER BY p.descripcion;
GO

DROP PROC IF EXISTS paClienteListar;
GO
CREATE PROC paClienteListar @parametro VARCHAR(50) AS
  SELECT id, nitCi, nombres, primerApellido, segundoApellido, razonSocial, telefono, direccion, tipoCliente, usuarioRegistro
  FROM Cliente
  WHERE estado = 1 AND (
        nitCi LIKE '%' + @parametro + '%' OR 
        nombres + ' ' + ISNULL(primerApellido,'') LIKE '%' + REPLACE(@parametro, ' ', '%') + '%' OR
        ISNULL(razonSocial,'') LIKE '%' + REPLACE(@parametro, ' ', '%') + '%'
  )
  ORDER BY nitCi;
GO

DROP PROC IF EXISTS paEmpleadoListar;
GO
CREATE PROC paEmpleadoListar @parametro VARCHAR(50) AS
  SELECT id, nombres, primerApellido, segundoApellido, ci, celular, direccion, cargo
  FROM Empleado
  WHERE estado = 1 AND (ci + nombres + primerApellido LIKE '%' + REPLACE(@parametro, ' ', '%') + '%')
  ORDER BY primerApellido, nombres;
GO

DROP PROC IF EXISTS paUsuarioListar;
GO
CREATE PROC paUsuarioListar @parametro VARCHAR(50) AS
  SELECT u.id, e.nombres, e.cargo, r.nombre, u.nombreUsuario
  FROM Usuario u
  INNER JOIN Empleado e ON u.idEmpleado = e.id
  INNER JOIN Rol r ON u.idRol = r.id
  WHERE u.estado = 1 AND (u.nombreUsuario + e.nombres + e.primerApellido LIKE '%' + REPLACE(@parametro, ' ', '%') + '%')
  ORDER BY u.nombreUsuario;
GO

DROP PROC IF EXISTS paProveedorListar;
GO
CREATE PROC paProveedorListar @parametro VARCHAR(50) AS
  SELECT id, razonSocial, pais, contactoPersona, telefono
  FROM Proveedor
  WHERE estado = 1 AND (razonSocial + contactoPersona + pais LIKE '%' + REPLACE(@parametro, ' ', '%') + '%')
  ORDER BY razonSocial;
GO



DROP PROC IF EXISTS dbo.paVentaListar;
GO
CREATE PROC dbo.paVentaListar @parametro VARCHAR(50) AS BEGIN
    SELECT v.id, v.fechaVenta, CONCAT(c.nombres, ' ', c.primerApellido) AS cliente, c.nitCi, CONCAT(e.nombres, ' ', e.primerApellido) AS vendedor, s.nombre AS sucursal, v.tipoPago, v.montoTotal
    FROM Venta v
    INNER JOIN Cliente c ON v.idCliente = c.id
    INNER JOIN Empleado e ON v.idEmpleado = e.id
    INNER JOIN Sucursal s ON v.idSucursal = s.id
    WHERE
        v.estado = 1
        AND CONCAT(
            c.nitCi, ' ',
            c.nombres, ' ',
            c.primerApellido, ' ',
            e.nombres, ' ',
            e.primerApellido, ' ',
            s.nombre, ' ',
            v.tipoPago
        ) LIKE '%' + REPLACE(@parametro, ' ', '%') + '%'
    ORDER BY v.id DESC;
END;
GO

DROP PROC IF EXISTS paCompraListar;
GO
CREATE PROC paCompraListar @parametro VARCHAR(50) AS BEGIN
  SELECT c.id, c.fechaCompra, p.razonSocial AS proveedor, p.pais, e.nombres + ' ' + e.primerApellido AS empleado, c.factura, c.costoTotal
    FROM Compra c
    INNER JOIN Proveedor p ON c.idProveedor = p.id
    INNER JOIN Empleado e ON c.idEmpleado = e.id
    WHERE c.estado = 1 
    AND CONCAT( c.id, ' ', p.razonSocial, ' ', p.pais, ' ', e.nombres, ' ', e.primerApellido, ' ', c.factura ) LIKE '%' + REPLACE(@parametro, ' ', '%') + '%'
    ORDER BY c.id DESC;
END;
GO




DROP PROC IF EXISTS paPantallaListarPorSucursal;
GO
CREATE PROC paPantallaListarPorSucursal
    @idSucursal INT,
    @parametro VARCHAR(50)
AS
BEGIN
    SELECT
        p.id,
        p.sku,
        p.descripcion,
        c.nombre AS calidad,
        p.precioVenta,
        i.stockActual
    FROM Pantalla p
    INNER JOIN Calidad c ON p.idCalidad = c.id
    INNER JOIN Inventario i
        ON p.id = i.idPantalla
    WHERE
        p.estado = 1
        AND c.estado = 1
        AND i.estado = 1
        AND i.idSucursal = @idSucursal
        AND i.stockActual > 0
        AND (
            p.sku + ' ' +
            p.descripcion + ' ' +
            c.nombre
        ) LIKE '%' + REPLACE(@parametro, ' ', '%') + '%'
    ORDER BY p.descripcion;
END;
GO


DROP PROC IF EXISTS paInventarioListar;
GO
CREATE PROC paInventarioListar @parametro VARCHAR(50) AS BEGIN
  SELECT i.id, s.nombre AS sucursal, p.sku, p.descripcion, c.nombre AS calidad, i.stockActual, i.stockMinimo, p.precioVenta
    FROM Inventario i
    INNER JOIN Sucursal s ON i.idSucursal = s.id
    INNER JOIN Pantalla p ON i.idPantalla = p.id
    INNER JOIN Calidad c ON p.idCalidad = c.id
    WHERE i.estado = 1 AND CONCAT( s.nombre, ' ', p.sku, ' ', p.descripcion, ' ', c.nombre ) LIKE '%' + REPLACE(@parametro, ' ', '%') + '%'
    ORDER BY s.nombre, p.descripcion;
END;
GO

DROP PROC IF EXISTS paInventarioStockBajo;
GO
CREATE PROC paInventarioStockBajo AS BEGIN
  SELECT i.id, s.nombre AS sucursal, p.sku, p.descripcion, c.nombre AS calidad, i.stockActual, i.stockMinimo
    FROM Inventario i
    INNER JOIN Sucursal s ON i.idSucursal = s.id
    INNER JOIN Pantalla p ON i.idPantalla = p.id
    INNER JOIN Calidad c ON p.idCalidad = c.id
    WHERE i.estado = 1 AND i.stockActual <= i.stockMinimo
    ORDER BY i.stockActual ASC;
END;
GO

DROP PROC IF EXISTS paMarcaListar;
GO
CREATE PROC paMarcaListar @parametro VARCHAR(50) AS
  SELECT nombre, usuarioRegistro, fechaRegistro, estado
  FROM Marca
  WHERE estado = 1 AND (nombre LIKE '%' + REPLACE(@parametro, ' ', '%') + '%')
  ORDER BY nombre;
GO

DROP PROC IF EXISTS paModeloListar;
GO
CREATE PROC paModeloListar @parametro VARCHAR(50) AS BEGIN
  SELECT m.id, ma.nombre AS marca, m.nombre AS modelo
    FROM Modelo m
    INNER JOIN Marca ma ON m.idMarca = ma.id
    WHERE m.estado = 1 AND CONCAT(ma.nombre, ' ', m.nombre) LIKE '%' + REPLACE(@parametro, ' ', '%') + '%'
    ORDER BY ma.nombre, m.nombre;
END;
GO

DROP PROC IF EXISTS paSucursalListar;
GO
CREATE PROC paSucursalListar @parametro VARCHAR(50) AS
  SELECT nombre, ciudad, direccion, telefono
  FROM Sucursal
  WHERE estado = 1 AND (nombre + ciudad LIKE '%' + REPLACE(@parametro, ' ', '%') + '%')
  ORDER BY nombre;
GO

-- DML (Datos Iniciales)
-- Datos tal como están cargados en la base LabOmnicell del proyecto.
-- Sucursal
SET IDENTITY_INSERT [Sucursal] ON;
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 'Sucursal Central', 'Sucre', 'Calle Junin N. 120', '76123456', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 'Sucursal Norte', 'Potosi', 'Av. Litoral N. 250', '76234567', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 'Sucursal Sur', 'Oruro', 'Calle Bolivar N. 80', '76345678', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 'Sucursal Centro', 'La Paz', 'Av. Mariscal Santa Cruz N. 1050', '76456789', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 'Sucursal El Alto', 'El Alto', 'Av. 6 de Marzo N. 420', '76567890', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 'Sucursal Valle', 'Cochabamba', 'Av. Heroinas N. 310', '76678901', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 'Sucursal Oriente', 'Santa Cruz', 'Av. Monseñor Rivero N. 515', '76789012', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 'Sucursal Chapaco', 'Tarija', 'Calle La Madrid N. 190', '76890123', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 'Sucursal Beni', 'Trinidad', 'Av. 6 de Agosto N. 280', '76901234', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Sucursal ([id], [nombre], [ciudad], [direccion], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 'Sucursal Pando', 'Cobija', 'Av. Fernandez Molina N. 140', '76012345', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
SET IDENTITY_INSERT [Sucursal] OFF;

-- Rol
SET IDENTITY_INSERT [Rol] ON;
INSERT INTO Rol ([id], [nombre], [descripcion], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 'Administrador', 'Control total del sistema', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Rol ([id], [nombre], [descripcion], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 'Vendedor', 'Encargado de atenciones y ventas', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Rol ([id], [nombre], [descripcion], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 'Cliente', 'Cliente registrado en el sistema', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
SET IDENTITY_INSERT [Rol] OFF;

-- Empleado
SET IDENTITY_INSERT [Empleado] ON;
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 1, 'Carlos', 'Mendoza', 'Rojas', '8976543', 70012345, 'Av. 6 de Agosto #450', 'Gerente General', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 1, 'Tifany', 'Perez', 'Montalvo', '6543281', 71234567, 'Calle España #123', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 1, 'Andres', 'Gomez', 'Vargas', '6543282', 71234568, 'Av. Hernando Siles #410', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 2, 'Fredy', 'Rios', 'Perez', '1534556', 78524174, 'Av. Litoral #150', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 2, 'Elena', 'Mamani', 'Quispe', '1534557', 78524175, 'Calle Padilla #88', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 3, 'Jorge Luis', 'Vargas', 'Fernandez', '9876541', 72045678, 'Calle Bolivar #210', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 3, 'Sofia', 'Chavez', 'Flores', '9876542', 72045679, 'Av. 6 de Octubre #55', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 4, 'Rodrigo', 'Flores', 'Calani', '7123458', 71239876, 'Zona Sopocachi, Calle 20 #320', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 4, 'Carla', 'Salazar', 'Mendoza', '4512390', 73456789, 'Av. Arce #2100', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 5, 'Miguel', 'Ticona', 'Choque', '6234512', 71829340, 'Zona Villa Fatima, Calle 2 #45', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 5, 'Lucia', 'Mamani', 'Poma', '3987652', 76543890, 'El Alto, Ceja, Av. 6 de Marzo #100', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 6, 'Fernando', 'Arce', 'Torrico', '5123491', 74123451, 'Av. Heroinas #512', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 6, 'Daniela', 'Vega', 'Rojas', '5123492', 74123452, 'Calle Ayacucho #304', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 7, 'Mateo', 'Justiniano', 'Suarez', '3891201', 75123451, 'Av. Monseñor Rivero #610', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 7, 'Camila', 'Paniagua', 'Ortiz', '3891202', 75123452, 'Equipetrol, Calle 5 #120', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 8, 'Sebastian', 'Aparicio', 'Lema', '4912301', 76123451, 'Calle La Madrid #230', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 8, 'Valentina', 'Castillo', 'Mendez', '4912302', 76123452, 'Av. Las Americas #415', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 9, 'Mauricio', 'Ribera', 'Saucedo', '5912301', 77123451, 'Av. 6 de Agosto #310', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1)
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 9, 'Natalia', 'Melgar', 'Vaca', '5912302', 77123452, 'Calle Cipriano Barace #90', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 10, 'Diego', 'Bazan', 'Añez', '6912301', 78123451, 'Av. Fernandez Molina #180', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 10, 'Paola', 'Cortez', 'Navarro', '6912302', 78123452, 'Barrio Mapajo, Calle 4 #72', 'Vendedor', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, 4, 'dgdfgdf', 'sdfsdf', 'sdfsdf', '434534', 87643521, 'german', 'Vendedor', 'admin', '2026-11-16T19:01:45.513', 1);
INSERT INTO Empleado ([id], [idSucursal], [nombres], [primerApellido], [segundoApellido], [ci], [celular], [direccion], [cargo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, 4, 'Rafael', 'Ticona', 'Mamani', '65432187', 87654321, 'German Busch', 'Vendedor', 'admin', '2026-11-16T19:13:08.953', 1);
SET IDENTITY_INSERT [Empleado] OFF;

-- Usuario
SET IDENTITY_INSERT [Usuario] ON;
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 1, 1, 'admin', 'hSJTvvrouOauu/yywlFmLs43BBxFF8bueo8LIs33Qtc=', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 2, 2, 'tperez', 'wfg2rl1LWQMQU7Ze+iIThT8wS1FZFodavEcO6cLYwgM=', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 3, 2, 'agomez', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 4, 2, 'frios', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 5, 2, 'emamani', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 6, 2, 'jvargas', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 7, 2, 'schavez', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 8, 2, 'rflores', 'IEm+pO5ujRtu9uYwTk3sF0Pcu2qQlbzKv5+NYqwV69c=', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 9, 2, 'csalazar', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 10, 2, 'mticona', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 11, 2, 'lmamani', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 12, 2, 'farce', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 13, 2, 'dvega', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 14, 2, 'mjustiniano', 'GblhRzLUN+qoN8mcFYBGJrxhqxIPAgF5IqDxjWzI/go=', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 15, 2, 'cpaniagua', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 16, 2, 'saparicio', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 17, 2, 'vcastillo', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 18, 2, 'mribera', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 19, 2, 'nmelgar', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 20, 2, 'dbazan', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 21, 2, 'pcortez', 'Q04sp73uUzMPFuEBS5xNLg==', 'NELSON\ASUS', '2026-11-16T17:25:44.593', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 28, 2, 'rafa', 'UVGM6YYV4ELji6vo0Yty7Q==', 'admin', '2026-11-16T19:13:40.790', 1);
INSERT INTO Usuario ([id], [idEmpleado], [idRol], [nombreUsuario], [clave], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, 1, 1, 'Carlos', 'xB1C+cpQagT2+lGx/EzPngqOlcO2301AB0sFRvftI8g=', 'admin', '2026-11-16T19:50:10.133', 1);
SET IDENTITY_INSERT [Usuario] OFF;

-- Marca
SET IDENTITY_INSERT [Marca] ON;
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 'Apple', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 'Samsung', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 'Xiaomi', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 'Tecno', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 'Infinix', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 'Sony', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 'Nokia', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 'ZTE', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 'Asus', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 'Lenovo', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 'Huawei', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 'Oppo', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 'Realme', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 'Honor', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 'Motorola', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 'Google', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 'OnePlus', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 'Vivo', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 'Nothing', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 'LG', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 'Alcatel', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
INSERT INTO Marca ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 'Itel', 'NELSON\ASUS', '2026-11-16T17:25:44.597', 1);
SET IDENTITY_INSERT [Marca] OFF;

-- Modelo
SET IDENTITY_INSERT [Modelo] ON;
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 1, 'iPhone X', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 1, 'iPhone XR', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 1, 'iPhone XS Max', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 1, 'iPhone 11', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 1, 'iPhone 11 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 1, 'iPhone 11 Pro Max', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 1, 'iPhone 12', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 1, 'iPhone 12 Mini', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 1, 'iPhone 12 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 1, 'iPhone 12 Pro Max', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 1, 'iPhone 13', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 1, 'iPhone 13 Mini', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 1, 'iPhone 13 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 1, 'iPhone 13 Pro Max', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 1, 'iPhone 14', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 1, 'iPhone 14 Plus', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 1, 'iPhone 14 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 1, 'iPhone 14 Pro Max', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 1, 'iPhone 15', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 1, 'iPhone 15 Plus', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 1, 'iPhone 15 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 1, 'iPhone 15 Pro Max', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, 1, 'iPhone 16', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (24, 1, 'iPhone 16 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (25, 1, 'iPhone 16 Pro Max', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (26, 2, 'Galaxy A04s', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, 2, 'Galaxy A05s', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, 2, 'Galaxy A13', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (29, 2, 'Galaxy A14', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (30, 2, 'Galaxy A15', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (31, 2, 'Galaxy A23', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (32, 2, 'Galaxy A24', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (33, 2, 'Galaxy A25', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (34, 2, 'Galaxy A33', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (35, 2, 'Galaxy A34', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (36, 2, 'Galaxy A35', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (37, 2, 'Galaxy A52s', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (38, 2, 'Galaxy A53', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (39, 2, 'Galaxy A54', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (40, 2, 'Galaxy A55', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (41, 2, 'Galaxy S21 FE', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (42, 2, 'Galaxy S22', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (43, 2, 'Galaxy S22 Ultra', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (44, 2, 'Galaxy S23', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (45, 2, 'Galaxy S23 FE', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (46, 2, 'Galaxy S23 Ultra', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (47, 2, 'Galaxy S24', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (48, 2, 'Galaxy S24 Ultra', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (49, 2, 'Galaxy Z Flip5', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (50, 2, 'Galaxy Z Fold5', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (51, 3, 'Redmi Note 10 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (52, 3, 'Redmi Note 11', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (53, 3, 'Redmi Note 11S', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (54, 3, 'Redmi Note 11 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (55, 3, 'Redmi Note 12', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (56, 3, 'Redmi Note 12S', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (57, 3, 'Redmi Note 12 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (58, 3, 'Redmi Note 13', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (59, 3, 'Redmi Note 13 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (60, 3, 'Redmi 12', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (61, 3, 'Redmi 12C', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (62, 3, 'Redmi 13C', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (63, 3, 'Poco M5s', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (64, 3, 'Poco X5 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (65, 3, 'Poco X6 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (66, 3, 'Poco F5', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (67, 3, 'Poco F6', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (68, 4, 'Spark Go 1', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (69, 4, 'Spark 10', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (70, 4, 'Spark 10 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (71, 4, 'Spark 20', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (72, 4, 'Spark 20C', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (73, 4, 'Spark 20 Pro+', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (74, 4, 'Camon 20', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (75, 4, 'Camon 20 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (76, 4, 'Pova 5', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (77, 4, 'Pova 6 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (78, 4, 'Camon 30 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (79, 5, 'Hot 30', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (80, 5, 'Hot 30i', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (81, 5, 'Note 30', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (82, 5, 'Note 30 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (83, 5, 'Hot 40i', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (84, 5, 'Hot 40 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (85, 5, 'Note 40', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (86, 5, 'Note 40 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (87, 5, 'Zero 30', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (88, 5, 'Smart 8', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (89, 6, 'Xperia 10 V', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (90, 6, 'Xperia 5 IV', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (91, 6, 'Xperia 1 V', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (92, 7, 'G22', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (93, 7, 'G42', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (94, 7, 'C32', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (95, 7, 'X30 5G', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (96, 8, 'Blade A73', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (97, 8, 'Blade V50', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (98, 8, 'Nubia Neo 5G', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (99, 8, 'Blade V41 Vita', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (100, 9, 'ROG Phone 6', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (101, 9, 'ROG Phone 7', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (102, 9, 'Zenfone 10', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (103, 9, 'ROG Phone 8', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (104, 10, 'Legion Y70', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (105, 10, 'K14', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (106, 10, 'Legion Duel 2', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (107, 11, 'Nova 11i', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (108, 11, 'P60 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (109, 11, 'Mate 50 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (110, 11, 'Nova 10 Se', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (111, 11, 'Pura 70', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (112, 11, 'Pura 70 Ultra', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (113, 11, 'Y9a', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (114, 12, 'Reno 10', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (115, 12, 'Reno 11', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (116, 12, 'Reno 11 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (117, 12, 'A78', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (118, 12, 'Find N3 Flip', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (119, 12, 'A58', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (120, 12, 'A38', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (121, 13, 'Realme 11 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (122, 13, 'Realme C55', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (123, 13, 'Realme GT 3', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (124, 13, 'Realme 12 Pro+', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (125, 13, 'Realme C67', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (126, 13, 'Realme C53', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (127, 14, 'Honor 90', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (128, 14, 'Honor X8a', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (129, 14, 'Honor X8b', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (130, 14, 'Magic5 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (131, 14, 'Honor X9b', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (132, 14, 'Magic6 Lite', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (133, 14, 'Honor 200', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (134, 14, 'Honor X7b', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (135, 15, 'Moto G84', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (136, 15, 'Moto G54', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1)
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (137, 15, 'Edge 40 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (138, 15, 'Moto G14', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (139, 15, 'Moto G24', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (140, 15, 'Edge 50 Fusion', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (141, 15, 'Edge 50 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (142, 15, 'Moto G34', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (143, 16, 'Pixel 7 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (144, 16, 'Pixel 8', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (145, 16, 'Pixel 8 Pro', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (146, 17, 'OnePlus 11', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (147, 17, 'OnePlus 12', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (148, 17, 'Nord 3', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (149, 18, 'Vivo V29', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (150, 18, 'Vivo Y36', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (151, 18, 'Vivo V30', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (152, 19, 'Phone (1)', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (153, 19, 'Phone (2)', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (154, 19, 'Phone (2a)', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (155, 20, 'Velvet 5G', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (156, 20, 'Wing 5G', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (157, 21, '1B (2022)', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (158, 21, '3L', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (159, 22, 'S23+', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (160, 22, 'P55 5G', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (161, 22, 'A70', 'NELSON\ASUS', '2026-11-16T17:25:44.623', 1);
INSERT INTO Modelo ([id], [idMarca], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (162, 21, 'ALCATEL13', 'admin', '2026-11-16T19:44:51.303', 1);
SET IDENTITY_INSERT [Modelo] OFF;

-- Calidad (ids fijos para que Pantalla.idCalidad sea estable)
SET IDENTITY_INSERT [Calidad] ON;
INSERT INTO Calidad ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 'AMOLED', 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Calidad ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 'Incell', 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Calidad ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 'OLED', 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Calidad ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 'OLED Original', 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Calidad ([id], [nombre], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 'Original', 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
SET IDENTITY_INSERT [Calidad] OFF;

-- Tecnologia (catalogo: LCD, OLED, Plastic OLED)
SET IDENTITY_INSERT [Tecnologia] ON;
INSERT INTO Tecnologia ([id], [nombre]) VALUES (1, 'LCD');
INSERT INTO Tecnologia ([id], [nombre]) VALUES (2, 'OLED');
INSERT INTO Tecnologia ([id], [nombre]) VALUES (3, 'Plastic OLED');
SET IDENTITY_INSERT [Tecnologia] OFF;


-- Pantalla
SET IDENTITY_INSERT [Pantalla] ON;
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 'IP13PRO-OL', 'Pantalla OLED Original iPhone 13 / 13 Pro / 12 Pro', 4, 850.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 'SGS22-INC', 'Pantalla Incell Universal Samsung S22 / A54 / S21 FE', 2, 300.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 'XMN10PR-OLED', 'Pantalla OLED Xiaomi Redmi Note 10 Pro / 11S / 11', 3, 350.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 'TCSG1-IPS', 'Pantalla IPS LCD Tecno Spark Go 1 / Spark 10 / 20', 5, 180.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 'IFN30PR-AM', 'Pantalla AMOLED Infinix Note 30 Pro / Note 40 Pro', 5, 320.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 'MTG84-OL', 'Pantalla pOLED Motorola Moto G84 / Edge 40 Pro', 3, 340.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 'HWP60PR-OL', 'Pantalla OLED Curva Huawei P60 Pro / Mate 50 Pro', 4, 780.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 'OPR10-AM', 'Pantalla AMOLED Oppo Reno 10 / Realme 11 Pro', 3, 360.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 'RL11PR-INC', 'Pantalla Incell Realme 11 Pro / C55 / C53', 2, 220.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 'HN90-OL', 'Pantalla OLED Curva Honor 90 / X9b', 4, 450.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 'IP15PRO-OL', 'Pantalla OLED Original iPhone 15 / 15 Pro / 15 Pro Max', 4, 1250.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 'SGS24-AMO', 'Pantalla Dynamic AMOLED Samsung Galaxy S24 / S24 Ultra', 1, 1100.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 'XN13PR-INC', 'Pantalla Incell Redmi Note 13 / Note 13 Pro', 2, 310.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 'SAM54-INC', 'Pantalla Incell Samsung Galaxy A34 / A35 / A54 / A55', 2, 250.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 'IP11-LCD', 'Pantalla LCD In-Cell iPhone 11 / 12 / 12 Mini', 2, 280.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 'OPR11-AMO', 'Pantalla AMOLED Curva Oppo Reno 11 / 11 Pro', 4, 520.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 'MOTG54-IPS', 'Pantalla IPS Motorola Moto G54 / G14 / G24 / G34', 5, 210.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 'HOMX9B-CUR', 'Pantalla Curva AMOLED Honor X9b / Magic6 Lite', 3, 610.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 'RL12PR-INC', 'Pantalla Incell Realme 12 Pro+ / C67 / A78', 2, 340.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 'XPOCOX5-AMO', 'Pantalla AMOLED Poco X5 Pro / X6 Pro / F5 / F6', 5, 410.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 'IP14PM-OL', 'Pantalla OLED Original iPhone 14 / 14 Pro / 14 Pro Max', 4, 1150.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 'IP16PM-OL', 'Pantalla Super Retina OLED iPhone 16 / 16 Pro / 16 Pro Max', 4, 1480.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, 'SGA14-IPS', 'Pantalla PLS LCD Samsung Galaxy A13 / A14 / A15 / A24', 5, 195.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (24, 'SGS23U-AMO', 'Pantalla Dynamic AMOLED 2X Galaxy S23 / S23 Ultra', 1, 980.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (25, 'SGZFL5-OL', 'Pantalla Plegable OLED Galaxy Z Flip5 / Z Fold5', 4, 1350.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (26, 'XMN12-AMO', 'Pantalla AMOLED Redmi Note 12 / Note 12S / Note 12 Pro', 1, 330.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, 'XM13C-IPS', 'Pantalla IPS LCD Redmi 12 / Redmi 13C / Redmi 12C', 5, 175.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1)
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, 'TCCAM20-AM', 'Pantalla AMOLED Tecno Camon 20 / Camon 20 Pro / Camon 30 Pro', 5, 310.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (29, 'IFH40I-IPS', 'Pantalla IPS 90Hz Infinix Hot 40i / Hot 30i / Smart 8', 5, 165.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (30, 'HWN11I-IPS', 'Pantalla FullView IPS Huawei Nova 11i / Nova 10 SE', 5, 240.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (31, 'GPX8P-OL', 'Pantalla Super Actua OLED Google Pixel 7 Pro / 8 / 8 Pro', 4, 890.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (32, 'OP12-AMO', 'Pantalla ProXDR AMOLED OnePlus 11 / 12 / Nord 3', 1, 760.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (33, 'VV29-CUR', 'Pantalla AMOLED Curva Vivo V29 / V30 / Y36', 3, 490.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (34, 'SNXP1V-OL', 'Pantalla 4K HDR OLED Sony Xperia 1 V / 5 IV / 10 V', 4, 820.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (35, 'ASROG7-AM', 'Pantalla 165Hz AMOLED Asus ROG Phone 6 / 7 / 8', 1, 740.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (36, 'NTHP2-OL', 'Pantalla Flexible LTPO OLED Nothing Phone (1) / (2) / (2a)', 4, 690.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (37, 'LGVLV-OL', 'Pantalla P-OLED Curva LG Velvet 5G / Wing 5G', 3, 540.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (38, 'HWPUR70-OL', 'Pantalla LTPO OLED Huawei Pura 70 / Pura 70 Ultra', 4, 1050.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (39, 'MTEDG50-OL', 'Pantalla pOLED Curva Motorola Edge 50 Fusion / Edge 50 Pro', 4, 580.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (40, 'HN200-AM', 'Pantalla AMOLED Curva Honor 200 / Honor X8b', 1, 510.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (41, 'IP13PM-INC', 'Pantalla Incell Económica iPhone 13 Pro Max / 14 Plus', 2, 390.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (42, 'IP11PM-OL', 'Pantalla OLED Soft iPhone 11 Pro / 11 Pro Max', 3, 620.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (43, 'SGS22U-OL', 'Pantalla Dynamic AMOLED Curva Galaxy S22 Ultra', 4, 940.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (44, 'TCPV6-IPS', 'Pantalla FHD+ 120Hz Tecno Pova 5 / Pova 6 Pro', 5, 260.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (45, 'IFNT40-AM', 'Pantalla AMOLED 120Hz Infinix Note 40 / Zero 30', 1, 370.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (46, 'IPX-OL', 'Pantalla OLED Soft iPhone X / XR / XS Max', 3, 330.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (47, 'SGA05-IPS', 'Pantalla PLS LCD Samsung Galaxy A04s / A05s', 5, 160.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (48, 'SGA52S-AM', 'Pantalla Super AMOLED Galaxy A52s / A33 / S23 FE', 1, 420.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (49, 'XMPM5-IPS', 'Pantalla FHD+ IPS Poco M5s / Redmi Note 11 Pro', 5, 235.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (50, 'TCSPK20C-IPS', 'Pantalla HD+ 90Hz Tecno Spark 20C / Itel A70', 5, 155.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (51, 'ITLS23P-AM', 'Pantalla AMOLED Curva Itel S23+ / P55 5G', 1, 290.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (52, 'OPA38-IPS', 'Pantalla IPS 90Hz Oppo A38 / A58 / Realme C53', 5, 190.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (53, 'HNX7B-IPS', 'Pantalla FHD+ 90Hz Honor X7b / Huawei Y9a', 5, 225.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (54, 'ALC3L-IPS', 'Pantalla HD+ Alcatel 1B (2022) / 3L', 5, 135.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (55, 'ZTENUB-IPS', 'Pantalla 120Hz ZTE Nubia Neo 5G / Blade V50', 5, 245.00, 150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.627', 1);
INSERT INTO Pantalla ([id], [sku], [descripcion], [idCalidad], [precioVenta], [stockTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (56, 'IPH13P', 'Con Marco', 2, 100.00, 0.00, 'admin', '2026-11-16T19:44:51.480', 1);
SET IDENTITY_INSERT [Pantalla] OFF;

-- Compatibilidad
SET IDENTITY_INSERT [Compatibilidad] ON;
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 1, 9, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 1, 11, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 1, 13, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 2, 39, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 2, 41, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 2, 42, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 3, 51, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 3, 52, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 3, 53, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 4, 68, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 4, 69, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 4, 71, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 4, 83, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 5, 79, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 5, 86, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 5, 82, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 5, 74, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 6, 90, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 6, 137, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 6, 135, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 7, 108, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 7, 109, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, 7, 111, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (24, 8, 114, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (25, 8, 96, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (26, 8, 121, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, 9, 121, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, 9, 122, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (29, 9, 101, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (30, 10, 104, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (31, 10, 127, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (32, 10, 131, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (33, 11, 19, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (34, 11, 20, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (35, 11, 21, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (36, 11, 22, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (37, 12, 46, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (38, 12, 47, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (39, 12, 48, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (40, 13, 57, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (41, 13, 58, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (42, 13, 59, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (43, 14, 39, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (44, 14, 40, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (45, 14, 35, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (46, 14, 36, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (47, 14, 38, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (48, 15, 7, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (49, 15, 8, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (50, 15, 4, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (51, 16, 115, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (52, 16, 116, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (53, 16, 118, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (54, 17, 142, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (55, 17, 136, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (56, 17, 138, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (57, 17, 139, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (58, 18, 131, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (59, 18, 132, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (60, 18, 129, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (61, 19, 119, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (62, 19, 124, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (63, 19, 125, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (64, 19, 117, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (65, 20, 64, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (66, 20, 65, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (67, 20, 66, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (68, 20, 67, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (69, 21, 15, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (70, 21, 17, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (71, 21, 18, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (72, 22, 23, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (73, 22, 24, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (74, 22, 25, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (75, 23, 28, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (76, 23, 29, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (77, 23, 30, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (78, 23, 31, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (79, 23, 32, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (80, 23, 33, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (81, 24, 46, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (82, 24, 44, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (83, 25, 49, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (84, 25, 50, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (85, 26, 57, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (86, 26, 55, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (87, 26, 56, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (88, 27, 60, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (89, 27, 61, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (90, 27, 62, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (91, 27, 88, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (92, 28, 78, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (93, 28, 74, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (94, 28, 75, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (95, 29, 68, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (96, 29, 80, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (97, 29, 83, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (98, 29, 88, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (99, 30, 107, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (100, 30, 110, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (101, 31, 143, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (102, 31, 144, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (103, 31, 145, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (104, 32, 146, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (105, 32, 147, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (106, 32, 148, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (107, 33, 149, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (108, 33, 150, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (109, 33, 151, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (110, 34, 89, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (111, 34, 90, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (112, 34, 91, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (113, 35, 101, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (114, 35, 103, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (115, 35, 100, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (116, 36, 152, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (117, 36, 153, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (118, 36, 154, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (119, 37, 155, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (120, 37, 156, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (121, 38, 111, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (122, 38, 112, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (123, 39, 140, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (124, 39, 141, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (125, 40, 129, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (126, 40, 128, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (127, 40, 133, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (128, 41, 16, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (129, 41, 14, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (130, 42, 5, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (131, 42, 6, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (132, 43, 43, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (133, 44, 76, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (134, 44, 77, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (135, 45, 87, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (136, 45, 84, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (137, 45, 85, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (138, 46, 1, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (139, 46, 2, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (140, 46, 3, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (141, 47, 26, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (142, 47, 27, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (143, 48, 37, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (144, 48, 34, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (145, 48, 45, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (146, 49, 54, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (147, 49, 63, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (148, 50, 72, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (149, 50, 161, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (150, 51, 159, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (151, 51, 160, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (152, 52, 126, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (153, 52, 119, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (154, 52, 120, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (155, 53, 134, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (156, 53, 113, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (157, 54, 157, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (158, 54, 158, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (159, 55, 97, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (160, 55, 98, 'NELSON\ASUS', '2026-11-16T17:25:44.663', 1);
INSERT INTO Compatibilidad ([id], [idPantalla], [idModelo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (161, 56, 162, 'admin', '2026-11-16T19:44:51.490', 1);
SET IDENTITY_INSERT [Compatibilidad] OFF;

-- Proveedor
SET IDENTITY_INSERT [Proveedor] ON;
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 'Shenzhen Mobile Parts Co., Ltd.', 'China', 'Wei Chen', '+86 755 8321 4567', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 'Global Tech Screens S.A.', 'Estados Unidos', 'Michael Carter', '+1 305 555 0192', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 'Importadora Repuestos Andinos S.R.L.', 'Bolivia', 'Carlos Torrico', '+591 71543210', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 'Guangzhou OLED Display Ltd.', 'China', 'Li Na', '+86 20 8765 1234', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 'Distribuidora Móvil del Sur', 'Chile', 'Javier Soto', '+56 9 8765 4321', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 'Panamá Electronics Wholesale Corp.', 'Panamá', 'Sofía Morales', '+507 6234 5678', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 'TechSupply Hong Kong Limited', 'Hong Kong', 'Kevin Wong', '+852 2345 6789', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 'Insumos Celulares Pacífico S.A.C.', 'Perú', 'Andrés Quispe', '+51 987 654 321', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 'Korea Display Solutions Inc.', 'Corea del Sur', 'Min-ho Park', '+82 2 3456 7890', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 'Comercializadora Digital Mercosur', 'Brasil', 'Lucas Silva', '+55 11 98765 4321', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 'Shenzhen Huaqiangbei LCD Group', 'China', 'Zhang Wei', '+86 755 8899 1122', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 'Miami Wireless Parts LLC', 'Estados Unidos', 'David Gómez', '+1 786 555 0144', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 'Taipei Amoled Tech Corp.', 'Taiwán', 'Chen Lin', '+886 2 2345 6789', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 'Iquique Zona Franca Móvil Ltda.', 'Chile', 'Patricio Muñoz', '+56 57 241 8899', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 'Bolivian Tech Distribution S.A.', 'Bolivia', 'Fernanda Ríos', '+591 77412589', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 'Dragon Display Components Ltd.', 'China', 'Liu Yang', '+86 755 6677 8899', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 'Arica Import & Export Mobile', 'Chile', 'RodrigoTapia', '+56 58 222 4455', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 'Lima Telecom Repuestos S.A.', 'Perú', 'Valeria Huamán', '+51 945 123 789', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 'Colon Free Zone Tech Trading', 'Panamá', 'Ricardo Méndez', '+507 6890 1234', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 'Altiplano Digital Importaciones', 'Bolivia', 'Jorge Mamani', '+591 71258963', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 'Import J&A', 'Brasil', 'Javier Mamani', '32165487', 'admin', '2026-11-16T18:48:35.910', 1);
INSERT INTO Proveedor ([id], [razonSocial], [pais], [contactoPersona], [telefono], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 'NED', 'Brasil', 'Daniel feng', '65432871', 'admin', '2026-11-16T19:59:51.593', 1);
SET IDENTITY_INSERT [Proveedor] OFF;

-- Compra
SET IDENTITY_INSERT [Compra] ON;
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 1, 1, '20260901', 'FAC-1001', 5400.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 2, 1, '20260905', 'FAC-1002', 3200.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 3, 1, '20260910', 'FAC-1003', 1500.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 4, 1, '20260915', 'FAC-1004', 5300.10, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 5, 1, '20260920', 'FAC-1005', 2800.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 6, 1, '20260925', 'FAC-1006', 3900.75, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 7, 1, '20261001', 'FAC-1007', 4600.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 8, 1, '20261005', 'FAC-1008', 2100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 9, 1, '20261010', 'FAC-1009', 6200.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 10, 1, '20261012', 'FAC-1010', 3100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 1, 1, '20261015', 'FAC-1011', 4100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 2, 1, '20261020', 'FAC-1012', 2500.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 3, 1, '20261025', 'FAC-1013', 4849.95, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 4, 1, '20261101', 'FAC-1014', 7100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 5, 1, '20261105', 'FAC-1015', 3300.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 6, 1, '20261108', 'FAC-1016', 4200.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 7, 1, '20261110', 'FAC-1017', 5900.50, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 8, 1, '20261112', 'FAC-1018', 2749.86, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 9, 1, '20261114', 'FAC-1019', 8300.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 10, 1, '20261115', 'FAC-1020', 3450.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 11, 1, '20261115', 'FAC-1021', 6399.91, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 12, 1, '20261115', 'FAC-1022', 4950.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, 13, 1, '20261115', 'FAC-1023', 5119.95, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (24, 14, 1, '20261116', 'FAC-1024', 3890.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (25, 15, 1, '20261116', 'FAC-1025', 2980.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (26, 1, 1, '20261116', 'FAC-1026', 7249.83, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, 4, 1, '20261116', 'FAC-1027', 6179.94, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, 9, 1, '20261116', 'FAC-1028', 8899.93, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (29, 11, 1, '20261116', 'FAC-1029', 4320.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (30, 14, 1, '20261116', 'FAC-1030', 5599.88, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (31, 16, 1, '20261116', 'FAC-1031', 4149.90, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (32, 17, 1, '20261116', 'FAC-1032', 2889.90, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (33, 18, 1, '20261116', 'FAC-1033', 3669.90, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (34, 19, 1, '20261116', 'FAC-1034', 5240.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (35, 20, 1, '20261116', 'FAC-1035', 1980.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (36, 2, 1, '20261116', 'FAC-1036', 6699.99, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (37, 6, 1, '20261116', 'FAC-1037', 4409.79, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (38, 12, 1, '20261116', 'FAC-1038', 7820.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (39, 15, 1, '20261116', 'FAC-1039', 3120.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (40, 16, 1, '20261116', 'FAC-1040', 5950.00, 'NELSON\ASUS', '2026-11-16T17:25:44.680', 1);
INSERT INTO Compra ([id], [idProveedor], [idEmpleado], [fechaCompra], [factura], [costoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (41, 19, 1, '20261116', 'FAC-2425', 4750.00, 'admin', '2026-11-16T19:48:46.490', 1);
SET IDENTITY_INSERT [Compra] OFF;

-- CompraDetalle
SET IDENTITY_INSERT [CompraDetalle] ON;
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 1, 1, 10.00, 540.00, 5400.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 2, 2, 16.00, 200.00, 3200.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 3, 4, 15.00, 100.00, 1500.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 4, 10, 18.00, 294.45, 5300.10, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 5, 15, 16.00, 175.00, 2800.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 6, 20, 15.00, 260.05, 3900.75, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 7, 11, 5.00, 920.00, 4600.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 8, 17, 15.00, 140.00, 2100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 9, 12, 8.00, 775.00, 6200.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 10, 13, 16.00, 193.75, 3100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 11, 21, 5.00, 820.00, 4100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 12, 23, 20.00, 125.00, 2500.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1)
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 13, 24, 7.00, 692.85, 4849.95, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 14, 25, 8.00, 887.50, 7100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 15, 26, 15.00, 220.00, 3300.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 16, 28, 20.00, 210.00, 4200.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 17, 31, 10.00, 590.05, 5900.50, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 18, 30, 18.00, 152.77, 2749.86, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 19, 22, 8.00, 1037.50, 8300.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 20, 33, 10.00, 345.00, 3450.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 21, 34, 11.00, 581.81, 6399.91, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 22, 35, 9.00, 550.00, 4950.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, 23, 36, 11.00, 465.45, 5119.95, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (24, 24, 37, 10.00, 389.00, 3890.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (25, 25, 38, 4.00, 745.00, 2980.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (26, 26, 39, 19.00, 381.57, 7249.83, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, 27, 40, 18.00, 343.33, 6179.94, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, 28, 43, 13.00, 684.61, 8899.93, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (29, 29, 44, 24.00, 180.00, 4320.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (30, 30, 45, 22.00, 254.54, 5599.88, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (31, 31, 46, 18.00, 230.55, 4149.90, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (32, 32, 47, 26.00, 111.15, 2889.90, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (33, 33, 48, 13.00, 282.30, 3669.90, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (34, 34, 49, 32.00, 163.75, 5240.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (35, 35, 50, 18.00, 110.00, 1980.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (36, 36, 51, 33.00, 203.03, 6699.99, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (37, 37, 52, 33.00, 133.63, 4409.79, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (38, 38, 53, 50.00, 156.40, 7820.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (39, 39, 54, 32.00, 97.50, 3120.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (40, 40, 55, 35.00, 170.00, 5950.00, 'NELSON\ASUS', '2026-11-16T17:25:44.683', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (41, 41, 56, 10.00, 100.00, 1000.00, 'admin', '2026-11-16T19:48:46.500', 1);
INSERT INTO CompraDetalle ([id], [idCompra], [idPantalla], [cantidad], [costoUnitario], [subtotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (42, 41, 14, 15.00, 250.00, 3750.00, 'admin', '2026-11-16T19:48:46.500', 1);
SET IDENTITY_INSERT [CompraDetalle] OFF;

-- Inventario
SET IDENTITY_INSERT [Inventario] ON;
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 1, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 1, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 1, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 1, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 1, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 1, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 1, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 1, 8, 13.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 1, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 1, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 1, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 1, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 1, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 1, 14, 23.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 1, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 1, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 1, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 1, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 1, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 1, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 2, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 2, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, 2, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (24, 2, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (25, 2, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (26, 2, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, 2, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, 2, 8, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (29, 2, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (30, 2, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (31, 2, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (32, 2, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (33, 2, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (34, 2, 14, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (35, 2, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (36, 2, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (37, 2, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (38, 2, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (39, 2, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (40, 2, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (41, 3, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (42, 3, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (43, 3, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (44, 3, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (45, 3, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (46, 3, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (47, 3, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (48, 3, 8, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (49, 3, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (50, 3, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (51, 3, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (52, 3, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (53, 3, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (54, 3, 14, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (55, 3, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (56, 3, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (57, 3, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (58, 3, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (59, 3, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (60, 3, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (61, 4, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (62, 4, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (63, 4, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (64, 4, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (65, 4, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (66, 4, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (67, 4, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (68, 4, 8, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (69, 4, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (70, 4, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (71, 4, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (72, 4, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (73, 4, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (74, 4, 14, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (75, 4, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (76, 4, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (77, 4, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (78, 4, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (79, 4, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (80, 4, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (81, 5, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (82, 5, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (83, 5, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (84, 5, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (85, 5, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (86, 5, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (87, 5, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (88, 5, 8, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (89, 5, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (90, 5, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (91, 5, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (92, 5, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (93, 5, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (94, 5, 14, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (95, 5, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (96, 5, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (97, 5, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (98, 5, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (99, 5, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (100, 5, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (101, 6, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (102, 6, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (103, 6, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (104, 6, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (105, 6, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (106, 6, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (107, 6, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (108, 6, 8, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (109, 6, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (110, 6, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (111, 6, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (112, 6, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (113, 6, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (114, 6, 14, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (115, 6, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (116, 6, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (117, 6, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (118, 6, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (119, 6, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (120, 6, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (121, 7, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (122, 7, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (123, 7, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (124, 7, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (125, 7, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (126, 7, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (127, 7, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (128, 7, 8, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (129, 7, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (130, 7, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (131, 7, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (132, 7, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (133, 7, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (134, 7, 14, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (135, 7, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (136, 7, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (137, 7, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (138, 7, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (139, 7, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (140, 7, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (141, 8, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (142, 8, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (143, 8, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (144, 8, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (145, 8, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (146, 8, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (147, 8, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (148, 8, 8, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (149, 8, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (150, 8, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (151, 8, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (152, 8, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (153, 8, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (154, 8, 14, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (155, 8, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (156, 8, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (157, 8, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (158, 8, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (159, 8, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (160, 8, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (161, 9, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (162, 9, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (163, 9, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (164, 9, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (165, 9, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (166, 9, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (167, 9, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (168, 9, 8, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (169, 9, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (170, 9, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (171, 9, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (172, 9, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (173, 9, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (174, 9, 14, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (175, 9, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (176, 9, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (177, 9, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (178, 9, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (179, 9, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (180, 9, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (181, 10, 1, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (182, 10, 2, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (183, 10, 3, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (184, 10, 4, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (185, 10, 5, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (186, 10, 6, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (187, 10, 7, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (188, 10, 8, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (189, 10, 9, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (190, 10, 10, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (191, 10, 11, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (192, 10, 12, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (193, 10, 13, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (194, 10, 14, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (195, 10, 15, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (196, 10, 16, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (197, 10, 17, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (198, 10, 18, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (199, 10, 19, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (200, 10, 20, 15.00, 3.00, 'NELSON\ASUS', '2026-11-16T17:25:44.703', 1);
INSERT INTO Inventario ([id], [idSucursal], [idPantalla], [stockActual], [stockMinimo], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (201, 1, 56, 0.00, 0.00, 'admin', '2026-11-16T19:48:46.500', 1);
SET IDENTITY_INSERT [Inventario] OFF;

-- Cliente
SET IDENTITY_INSERT [Cliente] ON;
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, '0', 'Consumidor', 'Final', NULL, NULL, '0000000', 'Sin Dirección', 'Consumidor Final', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, '6543210', 'Pedro', 'Guzman', 'Vargas', NULL, '72345678', 'Av. Las Américas #12, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, '5432109012', NULL, NULL, NULL, 'Servicios Técnicos Celular Express', '71234567', 'Calle España #210, Sucre', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, '7894561', 'Laura', 'Paredes', 'Salazar', 'Laura Paredes', '76541230', 'Calle Ayacucho #45, Potosí', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, '1029384015', 'Empresa', 'Representante', 'Legal', 'Importadora Móvil Bolivia S.R.L.', '70112233', 'Av. Camacho #1150, La Paz', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, '4561239', 'Roberto', 'Condori', 'Choque', 'Roberto Condori', '73098765', 'Zona 16 de Julio, Calle 3 #88, El Alto', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, '8877665019', 'Empresa', 'Representante', 'Legal', 'Centro de Reparaciones TechFix', '75432198', 'Av. Blanco Galindo Km 4, Cochabamba', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, '3216548', 'Valeria', 'Montaño', 'Ríos', 'Valeria Montaño', '79876543', 'Calle Sucre #310, Tarija', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, '9988776', 'Diego', 'Fernández', 'Alarcón', 'Diego Fernández', '71987654', 'Av. Ballivián #720, La Paz', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, '2030405011', 'Empresa', 'Representante', 'Legal', 'Mundo Digital y Repuestos', '74125896', 'Calle Huyustus #540, La Paz', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, '4125896', 'Oscar', 'Miranda', 'Tapia', 'Oscar Miranda', '72985412', 'Calle Bolívar #145, Oruro', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, '7418529014', NULL, NULL, NULL, 'Doctor Celular Santa Cruz S.R.L.', '76321458', 'Av. Cañoto #410, Santa Cruz', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, '8529634', 'Gabriela', 'Soliz', 'Antelo', 'Gabriela Soliz', '77854123', 'Calle 24 de Septiembre #190, Santa Cruz', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, '9638527', 'Hugo', 'Villarroel', 'Céspedes', 'Hugo Villarroel', '71458963', 'Av. América #820, Cochabamba', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, '3040506018', NULL, NULL, NULL, 'Laboratorio Móvil del Sur', '72963852', 'Calle General Trigo #312, Tarija', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, '1472583', 'Patricia', 'Lozada', 'Gutiérrez', 'Patricia Lozada', '76147258', 'Av. 6 de Agosto #510, Trinidad', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, '2583691', 'Esteban', 'Cuéllar', 'Morales', 'Esteban Cuéllar', '78258369', 'Av. Pando #220, Cobija', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, '4050607013', NULL, NULL, NULL, 'Repuestos y Pantallas El Alto', '71593574', 'Av. Juan Pablo II #1020, El Alto', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, '3692581', 'Mónica', 'Choquehuanca', 'Quispe', 'Mónica Choquehuanca', '73692581', 'Calle Junín #412, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, '5060708019', NULL, NULL, NULL, 'GSM Pro Reparaciones', '75824691', 'Calle Potosí #615, Oruro', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, '6070809012', 'Marcelo', 'Ricaldi', 'Flores', 'Marcelo Ricaldi', '72314569', 'Calle Sucre #500, Potosí', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, '7080901015', NULL, NULL, NULL, 'TecnoCell Soluciones Integrales', '79865412', 'Av. San Martín #320, Cochabamba', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, '8090102014', 'Claudia', 'Vargas', 'Paz', 'Claudia Vargas', '71239854', 'Calle Beni #110, Santa Cruz', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (24, '9010203017', NULL, NULL, NULL, 'ServiPhone Bolivia', '74521398', 'Av. 16 de Julio #1400, La Paz', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (25, '1234098011', 'Renán', 'Flores', 'Calani', 'Renán Flores', '76321987', 'Calle Pando #80, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (26, '6712345', 'Alejandro', 'Salvatierra', 'Cruz', NULL, '71894562', 'Calle Arenales #230, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, '8945612016', NULL, NULL, NULL, 'SmartFix Microsoldadura', '76981234', 'Av. Hernando Siles #890, Sucre', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, '5412398', 'Mariana', 'Villca', 'Orellana', NULL, '72456891', 'Calle Dalence #112, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (29, '7744112018', NULL, NULL, NULL, 'iStore Repuestos Bolivia', '75129874', 'Av. Cristóbal de Mendoza #340, Santa Cruz', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (30, '6123984', 'Javier', 'Torrico', 'Mendoza', NULL, '78451236', 'Av. Pando #415, Cochabamba', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (31, '7312456', 'Fabiana', 'Quispe', 'Mamani', NULL, '71542369', 'Calle Colón #310, La Paz', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (32, '9123456014', NULL, NULL, NULL, 'MegaScreen Importaciones S.R.L.', '76451289', 'Av. El Trompillo #620, Santa Cruz', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (33, '8412365', 'Rodrigo', 'Aramayo', 'Zeballos', NULL, '72984512', 'Calle Olañeta #145, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (34, '6512389', 'Paola', 'Céspedes', 'Rivero', NULL, '77451296', 'Calle Sucre #610, Santa Cruz', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (35, '5123987012', NULL, NULL, NULL, 'Centro Técnico Apple & Android', '71984563', 'Av. Ballivián #980, Cochabamba', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (36, '7912348', 'Mauricio', 'Pinto', 'Aguilar', NULL, '76129845', 'Calle Bolívar #420, Tarija', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (37, '8234561', 'Daniela', 'Ortuño', 'Soria', NULL, '72541298', 'Calle Ayacucho #215, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (38, '6345128019', NULL, NULL, NULL, 'FixIt Bolivia S.A.', '74129856', 'Av. Arce #1890, La Paz', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (39, '9456123', 'Cristian', 'Choque', 'Yujra', NULL, '71854236', 'Av. 6 de Marzo #750, El Alto', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (40, '7561234', 'Verónica', 'Méndez', 'Castro', NULL, '76984512', 'Calle La Paz #330, Oruro', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (41, '8671234011', NULL, NULL, NULL, 'Digital Parts Potosí', '78451296', 'Calle Hoyos #190, Potosí', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (42, '6781234', 'Sergio', 'Balderrama', 'Paz', NULL, '77124589', 'Av. América #1120, Cochabamba', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (43, '5891234', 'Andrea', 'Navarro', 'Lema', NULL, '76541289', 'Calle General Trigo #450, Tarija', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (44, '7901234015', NULL, NULL, NULL, 'Pantallas Express Beni', '73124589', 'Av. 6 de Agosto #710, Trinidad', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (45, '8012345', 'Luis Fernando', 'Gutiérrez', 'Roca', NULL, '78945123', 'Av. Tte. Cornejo #310, Cobija', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (46, '6112233', 'Natalia', 'Serrano', 'Daza', NULL, '71245896', 'Calle Loa #340, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (47, '7223344012', NULL, NULL, NULL, 'MovilTech Sucre S.R.L.', '76451298', 'Av. Venezuela #510, Sucre', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (48, '8334455', 'Fernando', 'Caballero', 'Ruiz', NULL, '72984561', 'Zona El Tejar, Calle 4 #22, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (49, '9445566018', NULL, NULL, NULL, 'CellMaster Bolivia', '75412369', 'Av. Banzer Km 3, Santa Cruz', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (50, '5556677', 'Camila', 'Velásquez', 'Ortiz', NULL, '71985412', 'Calle Potosí #890, La Paz', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (51, '6667788015', NULL, NULL, NULL, 'Pantallas y Táctiles Cochabamba', '77412589', 'Calle Esteban Arze #420, Cochabamba', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (52, '7778899', 'Eduardo', 'Salinas', 'Chávez', NULL, '76123987', 'Calle 15 de Abril #210, Tarija', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (53, '8889900', 'Patricia', 'Rocabado', 'Vega', NULL, '72345123', 'Calle Bolívar #610, Oruro', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (54, '9990011014', NULL, NULL, NULL, 'Refacciones Móviles El Alto', '71569842', 'Ceja El Alto, Calle 1 #55, El Alto', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (55, '4112233', 'Gonzalo', 'Molina', 'Paredes', NULL, '78412563', 'Calle Bustillos #410, Potosí', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (56, '5223344', 'Silvia', 'Terrazas', 'Lozano', NULL, '73412589', 'Av. Germán Busch #320, Trinidad', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (57, '6334455011', NULL, NULL, NULL, 'Pando Celular Service', '78912345', 'Av. 9 de Febrero #180, Cobija', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (58, '7445566', 'Marco Antonio', 'Zeballos', 'Prado', NULL, '72654987', 'Calle Calvo #190, Sucre', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (59, '8556677019', NULL, NULL, NULL, 'Doctor Pantalla S.R.L.', '75698412', 'Av. Irala #480, Santa Cruz', 'Técnico Mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (60, '9667788', 'Karina', 'Peñaranda', 'Soliz', NULL, '71894512', 'Av. Villazón Km 2, Cochabamba', 'Minorista', 'NELSON\ASUS', '2026-11-16T17:25:44.667', 1);
INSERT INTO Cliente ([id], [nitCi], [nombres], [primerApellido], [segundoApellido], [razonSocial], [telefono], [direccion], [tipoCliente], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (61, '1234567', '', '', '', 'Compra', '', '', 'Minorista', 'admin', '2026-11-16T19:56:41.230', 1);
SET IDENTITY_INSERT [Cliente] OFF;

-- Venta
SET IDENTITY_INSERT [Venta] ON;
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 2, 2, 1, '20261002', 'Efectivo', 850.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 3, 3, 1, '20261003', 'QR', 650.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 4, 4, 2, '20261004', 'Transferencia', 300.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 5, 5, 2, '20261005', 'Efectivo', 700.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 11, 6, 3, '20261006', 'QR', 350.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 6, 8, 4, '20261007', 'Efectivo', 180.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 7, 10, 5, '20261008', 'Transferencia', 640.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 12, 12, 6, '20261009', 'QR', 340.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 8, 14, 7, '20261010', 'Efectivo', 780.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 9, 16, 8, '20261011', 'Transferencia', 360.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 16, 18, 9, '20261012', 'Efectivo', 440.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 17, 20, 10, '20261013', 'QR', 900.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 10, 7, 3, '20261014', 'Efectivo', 500.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 13, 9, 4, '20261015', 'Transferencia', 1200.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 14, 11, 5, '20261018', 'QR', 450.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 15, 13, 6, '20261020', 'Efectivo', 850.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 18, 15, 7, '20261022', 'Transferencia', 1100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 19, 17, 8, '20261025', 'QR', 310.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 20, 19, 9, '20261028', 'Efectivo', 620.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 21, 21, 10, '20261030', 'Transferencia', 750.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 22, 2, 1, '20261101', 'QR', 1250.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 23, 4, 2, '20261103', 'Efectivo', 1100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, 24, 6, 3, '20261105', 'Transferencia', 310.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (24, 25, 8, 4, '20261107', 'Efectivo', 280.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (25, 2, 10, 5, '20261110', 'QR', 520.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (26, 26, 1, 1, '20261111', 'Efectivo', 1150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, 27, 2, 1, '20261111', 'Transferencia', 2120.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, 1, 3, 1, '20261112', 'Efectivo', 340.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (29, 28, 1, 1, '20261112', 'QR', 610.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (30, 29, 14, 7, '20261113', 'Transferencia', 2960.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (31, 30, 12, 6, '20261113', 'Efectivo', 890.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (32, 3, 2, 1, '20261114', 'QR', 1560.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (33, 1, 1, 1, '20261114', 'Efectivo', 250.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (34, 5, 8, 4, '20261115', 'Transferencia', 1960.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (35, 7, 13, 6, '20261115', 'QR', 1350.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (36, 26, 3, 1, '20261115', 'Efectivo', 490.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (37, 27, 1, 1, '20261116', 'Transferencia', 1775.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (38, 1, 2, 1, '20261116', 'Efectivo', 195.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (39, 28, 3, 1, '20261116', 'QR', 760.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (40, 2, 1, 1, '20261116', 'Efectivo', 1190.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (41, 31, 9, 4, '20261116', 'Efectivo', 690.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (42, 32, 15, 7, '20261116', 'Transferencia', 2100.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (43, 33, 2, 1, '20261116', 'QR', 580.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (44, 34, 14, 7, '20261116', 'Efectivo', 510.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (45, 35, 12, 6, '20261116', 'Transferencia', 1480.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (46, 36, 16, 8, '20261116', 'Efectivo', 390.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (47, 37, 3, 1, '20261116', 'Efectivo', 620.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (48, 38, 8, 4, '20261116', 'QR', 940.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (49, 39, 10, 5, '20261116', 'Efectivo', 260.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (50, 40, 6, 3, '20261116', 'Transferencia', 370.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (51, 41, 4, 2, '20261116', 'QR', 1150.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (52, 42, 13, 6, '20261116', 'Efectivo', 820.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (53, 43, 17, 8, '20261116', 'QR', 740.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (54, 44, 18, 9, '20261116', 'Efectivo', 540.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (55, 45, 20, 10, '20261116', 'Transferencia', 1050.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (56, 1, 3, 1, '20261116', 'Efectivo', 280.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (57, 26, 2, 1, '20261116', 'QR', 980.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (58, 27, 3, 1, '20261116', 'Transferencia', 1350.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (59, 28, 2, 1, '20261116', 'Efectivo', 410.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (60, 33, 1, 1, '20261116', 'QR', 1480.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (61, 37, 1, 1, '20261116', 'Efectivo', 520.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (62, 19, 2, 1, '20261116', 'Transferencia', 890.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (63, 25, 3, 1, '20261116', 'Efectivo', 760.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (64, 1, 2, 1, '20261116', 'Efectivo', 175.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (65, 3, 1, 1, '20261116', 'Transferencia', 2460.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (66, 46, 2, 1, '20261116', 'Efectivo', 330.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (67, 47, 3, 1, '20261116', 'Transferencia', 1680.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (68, 48, 2, 1, '20261116', 'QR', 235.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (69, 49, 14, 7, '20261116', 'Transferencia', 1950.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (70, 50, 8, 4, '20261116', 'Efectivo', 420.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (71, 51, 12, 6, '20261116', 'QR', 870.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (72, 52, 16, 8, '20261116', 'Efectivo', 190.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (73, 53, 6, 3, '20261116', 'Transferencia', 450.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (74, 54, 10, 5, '20261116', 'QR', 1140.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (75, 55, 4, 2, '20261116', 'Efectivo', 245.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (76, 56, 18, 9, '20261116', 'QR', 320.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (77, 57, 20, 10, '20261116', 'Transferencia', 680.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1)
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (78, 58, 2, 1, '20261116', 'Efectivo', 540.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (79, 59, 15, 7, '20261116', 'Transferencia', 2050.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (80, 60, 13, 6, '20261116', 'QR', 310.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (81, 1, 3, 1, '20261116', 'Efectivo', 160.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (82, 46, 1, 1, '20261116', 'QR', 940.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (83, 47, 2, 1, '20261116', 'Transferencia', 1520.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (84, 48, 3, 1, '20261116', 'Efectivo', 290.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (85, 58, 1, 1, '20261116', 'QR', 740.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (86, 49, 15, 7, '20261116', 'Transferencia', 1860.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (87, 50, 9, 4, '20261116', 'Efectivo', 580.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (88, 51, 13, 6, '20261116', 'Transferencia', 1320.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (89, 54, 11, 5, '20261116', 'Efectivo', 490.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (90, 55, 5, 2, '20261116', 'QR', 610.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (91, 1, 2, 1, '20261116', 'Efectivo', 155.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (92, 2, 3, 1, '20261116', 'QR', 820.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (93, 3, 2, 1, '20261116', 'Transferencia', 1960.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (94, 19, 3, 1, '20261116', 'Efectivo', 370.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (95, 25, 2, 1, '20261116', 'QR', 690.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (96, 46, 3, 1, '20261116', 'Efectivo', 225.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (97, 47, 1, 1, '20261116', 'Transferencia', 2720.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (98, 58, 2, 1, '20261116', 'QR', 480.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (99, 1, 1, 1, '20261116', 'Efectivo', 350.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (100, 27, 2, 1, '20261116', 'Transferencia', 1630.00, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (101, 61, 1, 1, '20261116', 'Efectivo', 2750.00, 'admin', '2026-11-16T19:57:01.223', 1);
INSERT INTO Venta ([id], [idCliente], [idEmpleado], [idSucursal], [fechaVenta], [tipoPago], [montoTotal], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (102, 61, 1, 1, '20261116', 'Transferencia', 720.00, 'admin', '2026-11-16T19:58:18.773', 1);
SET IDENTITY_INSERT [Venta] OFF;

-- VentaDetalle
SET IDENTITY_INSERT [VentaDetalle] ON;
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (1, 1, 1, 1.00, 850.00, 850.00, 'Garantía 30 días por defectos de fábrica', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (2, 2, 3, 1.00, 350.00, 350.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (3, 2, 2, 1.00, 300.00, 300.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (4, 3, 2, 1.00, 300.00, 300.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (5, 4, 3, 2.00, 350.00, 700.00, 'Instalación verificada en tienda', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (6, 5, 3, 1.00, 350.00, 350.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (7, 6, 4, 1.00, 180.00, 180.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (8, 7, 5, 2.00, 320.00, 640.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (9, 8, 6, 1.00, 340.00, 340.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (10, 9, 7, 1.00, 780.00, 780.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (11, 10, 8, 1.00, 360.00, 360.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1)
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (12, 11, 9, 2.00, 220.00, 440.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (13, 12, 10, 2.00, 450.00, 900.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (14, 13, 14, 2.00, 250.00, 500.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (15, 14, 8, 2.00, 360.00, 720.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (16, 14, 30, 2.00, 240.00, 480.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (17, 15, 10, 1.00, 450.00, 450.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (18, 16, 1, 1.00, 850.00, 850.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (19, 17, 12, 1.00, 1100.00, 1100.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (20, 18, 13, 1.00, 310.00, 310.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (21, 19, 13, 2.00, 310.00, 620.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (22, 20, 14, 3.00, 250.00, 750.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (23, 21, 11, 1.00, 1250.00, 1250.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (24, 22, 12, 1.00, 1100.00, 1100.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (25, 23, 13, 1.00, 310.00, 310.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (26, 24, 15, 1.00, 280.00, 280.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (27, 25, 16, 1.00, 520.00, 520.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (28, 26, 21, 1.00, 1150.00, 1150.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (29, 27, 1, 2.00, 850.00, 1700.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (30, 27, 17, 2.00, 210.00, 420.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (31, 28, 6, 1.00, 340.00, 340.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (32, 29, 18, 1.00, 610.00, 610.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (33, 30, 22, 2.00, 1480.00, 2960.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (34, 31, 31, 1.00, 890.00, 890.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (35, 32, 7, 2.00, 780.00, 1560.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (36, 33, 14, 1.00, 250.00, 250.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (37, 34, 24, 2.00, 980.00, 1960.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (38, 35, 25, 1.00, 1350.00, 1350.00, 'Pantalla plegable verificada', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (39, 36, 33, 1.00, 490.00, 490.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (40, 37, 21, 1.00, 1150.00, 1150.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (41, 37, 10, 1.00, 450.00, 450.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (42, 37, 27, 1.00, 175.00, 175.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (43, 38, 23, 1.00, 195.00, 195.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (44, 39, 32, 1.00, 760.00, 760.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (45, 40, 1, 1.00, 850.00, 850.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (46, 40, 6, 1.00, 340.00, 340.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (47, 41, 36, 1.00, 690.00, 690.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (48, 42, 38, 2.00, 1050.00, 2100.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (49, 43, 39, 1.00, 580.00, 580.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (50, 44, 40, 1.00, 510.00, 510.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (51, 45, 22, 1.00, 1480.00, 1480.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (52, 46, 41, 1.00, 390.00, 390.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (53, 47, 42, 1.00, 620.00, 620.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (54, 48, 43, 1.00, 940.00, 940.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (55, 49, 44, 1.00, 260.00, 260.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (56, 50, 45, 1.00, 370.00, 370.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (57, 51, 21, 1.00, 1150.00, 1150.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (58, 52, 34, 1.00, 820.00, 820.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (59, 53, 35, 1.00, 740.00, 740.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (60, 54, 37, 1.00, 540.00, 540.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (61, 55, 38, 1.00, 1050.00, 1050.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (62, 56, 15, 1.00, 280.00, 280.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (63, 57, 24, 1.00, 980.00, 980.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (64, 58, 25, 1.00, 1350.00, 1350.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (65, 59, 20, 1.00, 410.00, 410.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (66, 60, 22, 1.00, 1480.00, 1480.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (67, 61, 16, 1.00, 520.00, 520.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (68, 62, 31, 1.00, 890.00, 890.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (69, 63, 32, 1.00, 760.00, 760.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (70, 64, 27, 1.00, 175.00, 175.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (71, 65, 11, 1.00, 1250.00, 1250.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (72, 65, 18, 1.00, 610.00, 610.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (73, 65, 2, 2.00, 300.00, 600.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (74, 66, 46, 1.00, 330.00, 330.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (75, 67, 48, 4.00, 420.00, 1680.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (76, 68, 49, 1.00, 235.00, 235.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (77, 69, 51, 5.00, 290.00, 1450.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1)
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (78, 69, 14, 2.00, 250.00, 500.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (79, 70, 48, 1.00, 420.00, 420.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (80, 71, 51, 3.00, 290.00, 870.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (81, 72, 52, 1.00, 190.00, 190.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (82, 73, 53, 2.00, 225.00, 450.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (83, 74, 52, 6.00, 190.00, 1140.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (84, 75, 55, 1.00, 245.00, 245.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (85, 76, 5, 1.00, 320.00, 320.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (86, 77, 6, 2.00, 340.00, 680.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (87, 78, 37, 1.00, 540.00, 540.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (88, 79, 1, 2.00, 850.00, 1700.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (89, 79, 27, 2.00, 175.00, 350.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (90, 80, 13, 1.00, 310.00, 310.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (91, 81, 47, 1.00, 160.00, 160.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (92, 82, 43, 1.00, 940.00, 940.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (93, 83, 32, 2.00, 760.00, 1520.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (94, 84, 51, 1.00, 290.00, 290.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (95, 85, 35, 1.00, 740.00, 740.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (96, 86, 42, 3.00, 620.00, 1860.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (97, 87, 39, 1.00, 580.00, 580.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (98, 88, 26, 4.00, 330.00, 1320.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (99, 89, 33, 1.00, 490.00, 490.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (100, 90, 18, 1.00, 610.00, 610.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (101, 91, 50, 1.00, 155.00, 155.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (102, 92, 34, 1.00, 820.00, 820.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (103, 93, 24, 2.00, 980.00, 1960.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (104, 94, 45, 1.00, 370.00, 370.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (105, 95, 36, 1.00, 690.00, 690.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (106, 96, 53, 1.00, 225.00, 225.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (107, 97, 22, 1.00, 1480.00, 1480.00, 'Garantía 30 días', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (108, 97, 42, 2.00, 620.00, 1240.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (109, 98, 30, 2.00, 240.00, 480.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (110, 99, 3, 1.00, 350.00, 350.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (111, 100, 1, 1.00, 850.00, 850.00, 'Pedido técnico mayorista', 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (112, 100, 41, 2.00, 390.00, 780.00, NULL, 'NELSON\ASUS', '2026-11-16T17:25:44.707', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (113, 101, 14, 7.00, 250.00, 1750.00, NULL, 'admin', '2026-11-16T19:57:01.223', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (114, 101, 56, 10.00, 100.00, 1000.00, NULL, 'admin', '2026-11-16T19:57:01.223', 1);
INSERT INTO VentaDetalle ([id], [idVenta], [idPantalla], [cantidad], [precioUnitario], [subtotal], [observacionGarantia], [usuarioRegistro], [fechaRegistro], [estado]) VALUES (115, 102, 8, 2.00, 360.00, 720.00, NULL, 'admin', '2026-11-16T19:58:18.773', 1);
SET IDENTITY_INSERT [VentaDetalle] OFF;

GO

SELECT * FROM Rol;
SELECT * FROM Empleado;
SELECT * FROM Usuario;
SELECT * FROM Marca;
SELECT * FROM Modelo;
SELECT * FROM Pantalla;
SELECT * FROM Inventario;
SELECT * FROM Sucursal;
SELECT * FROM Cliente;
SELECT * FROM Venta;
/* -------------------------------------------------------------------------
 RESUMEN DE LA CARGA
   ------------------------------------------------------------------------- */
SELECT 'Sucursal' AS tabla, COUNT(*) AS filas FROM Sucursal
UNION ALL SELECT 'Modelo', COUNT(*) FROM Modelo
UNION ALL SELECT 'Pantalla', COUNT(*) FROM Pantalla
UNION ALL SELECT 'Compatibilidad', COUNT(*) FROM Compatibilidad
UNION ALL SELECT 'Proveedor', COUNT(*) FROM Proveedor
UNION ALL SELECT 'Cliente', COUNT(*) FROM Cliente
UNION ALL SELECT 'Compra', COUNT(*) FROM Compra
UNION ALL SELECT 'CompraDetalle', COUNT(*) FROM CompraDetalle
UNION ALL SELECT 'Inventario', COUNT(*) FROM Inventario
UNION ALL SELECT 'Venta', COUNT(*) FROM Venta
UNION ALL SELECT 'VentaDetalle', COUNT(*) FROM VentaDetalle
UNION ALL SELECT 'Tecnologia', COUNT(*) FROM Tecnologia;
GO
