SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
GO

CREATE TABLE dbo.Estado (
    IdEstado int NOT NULL,
    Nombre varchar(50) NULL,
    CONSTRAINT PK_Estado PRIMARY KEY CLUSTERED (IdEstado)
);
GO

CREATE TABLE dbo.Universidad (
    IdUniversidad int IDENTITY(1,1) NOT NULL,
    Nombre varchar(50) NOT NULL,
    NombreLargo varchar(100) NULL,
    IdEstado int NOT NULL CONSTRAINT DF_Universidad_IdEstado DEFAULT ((1)),
    CONSTRAINT PK_Universidad PRIMARY KEY CLUSTERED (IdUniversidad)
);
GO

CREATE TABLE dbo.Sede (
    IdSede int IDENTITY(1,1) NOT NULL,
    IdUniversidad int NOT NULL,
    Nombre varchar(100) NOT NULL,
    IdEstado int NOT NULL CONSTRAINT DF_Sede_IdEstado DEFAULT ((1)),
    CONSTRAINT PK_Sede PRIMARY KEY CLUSTERED (IdSede)
);
GO

CREATE TABLE dbo.Carrera (
    IdCarrera int IDENTITY(1,1) NOT NULL,
    Nombre varchar(50) NOT NULL,
    IdEstado int NOT NULL CONSTRAINT DF_Carrera_IdEstado DEFAULT ((1)),
    CONSTRAINT PK_Carrera PRIMARY KEY CLUSTERED (IdCarrera)
);
GO

CREATE TABLE dbo.UsuarioTipo (
    IdTipoUsuario int IDENTITY(1,1) NOT NULL,
    Tipo varchar(50) NOT NULL,
    CONSTRAINT PK_UsuarioTipo PRIMARY KEY CLUSTERED (IdTipoUsuario)
);
GO

CREATE TABLE dbo.Usuario (
    IdUsuario int IDENTITY(1,1) NOT NULL,
    Nombres varchar(50) NOT NULL,
    Apellidos varchar(50) NOT NULL,
    Username varchar(50) NOT NULL,
    Password varchar(200) NOT NULL,
    IdSede int NULL,
    IdTipoUsuario int NOT NULL,
    Rut varchar(15) NULL,
    IdCarrera int NULL,
    FechaNacimiento varchar(20) NULL,
    IdEstado int NOT NULL CONSTRAINT DF_Usuario_Borrado DEFAULT ((1)),
    CONSTRAINT PK_Usuario PRIMARY KEY CLUSTERED (IdUsuario)
);
GO

CREATE TABLE dbo.Vacuna (
    IdVacuna int IDENTITY(1,1) NOT NULL,
    Vacuna varchar(50) NULL,
    Folio varchar(100) NULL,
    IdEstado int NOT NULL CONSTRAINT DF_Vacuna_IdEstado DEFAULT ((1)),
    CONSTRAINT PK_Vacuna PRIMARY KEY CLUSTERED (IdVacuna)
);
GO

/* La tabla original no tiene clave primaria ni restricción UNIQUE. */
CREATE TABLE dbo.UsuarioVacuna (
    IdUsuarioVacuna int IDENTITY(1,1) NOT NULL,
    IdVacuna int NOT NULL,
    IdUsuario int NOT NULL,
    Fecha date NOT NULL,
    Numero int NULL,
    Observacion varchar(50) NULL
);
GO

CREATE TABLE dbo.Certificado (
    IdCertificado int IDENTITY(1,1) NOT NULL,
    IdUsuario int NULL,
    Hash varchar(50) NULL,
    FechaGenerado datetime NULL,
    URL varchar(200) NULL,
    CONSTRAINT PK_Certificado PRIMARY KEY CLUSTERED (IdCertificado)
);
GO

/* Objetos de soporte de diagramas presentes en la base original. */
CREATE TABLE dbo.sysdiagrams (
    name sysname NOT NULL,
    principal_id int NOT NULL,
    diagram_id int IDENTITY(1,1) NOT NULL,
    version int NULL,
    definition varbinary(max) NULL,
    CONSTRAINT PK__sysdiagr__C2B05B61DBBB3B39 PRIMARY KEY CLUSTERED (diagram_id),
    CONSTRAINT UK_principal_name UNIQUE NONCLUSTERED (principal_id, name)
);
GO
