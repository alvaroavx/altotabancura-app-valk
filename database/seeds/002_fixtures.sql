/*
 * Datos completamente ficticios para el laboratorio local.
 * Las contraseñas llegan como variables SQLCMD y son independientes de los RUT.
 * SHA-1 se conserva sólo para reproducir el contrato original; no es una recomendación.
 */
SET XACT_ABORT ON;
GO
BEGIN TRANSACTION;

SET IDENTITY_INSERT dbo.Universidad ON;
INSERT dbo.Universidad(IdUniversidad,Nombre,NombreLargo,IdEstado) VALUES
    (1,'VALK QA Universidad A','Universidad ficticia A',1),
    (2,'VALK QA Universidad B','Universidad ficticia B',1);
SET IDENTITY_INSERT dbo.Universidad OFF;

SET IDENTITY_INSERT dbo.Sede ON;
INSERT dbo.Sede(IdSede,IdUniversidad,Nombre,IdEstado) VALUES
    (1,1,'VALK QA Sede A',1),
    (2,2,'VALK QA Sede B',1);
SET IDENTITY_INSERT dbo.Sede OFF;

SET IDENTITY_INSERT dbo.Carrera ON;
INSERT dbo.Carrera(IdCarrera,Nombre,IdEstado) VALUES
    (1,'Carrera ficticia A',1),
    (2,'Carrera ficticia B',1);
SET IDENTITY_INSERT dbo.Carrera OFF;

SET IDENTITY_INSERT dbo.Vacuna ON;
INSERT dbo.Vacuna(IdVacuna,Vacuna,Folio,IdEstado) VALUES
    (1,'VACUNA FICTICIA A','LOTE-QA-A',1),
    (2,'VACUNA FICTICIA B','LOTE-QA-B',1),
    (3,'VACUNA FICTICIA C','LOTE-QA-C',1);
SET IDENTITY_INSERT dbo.Vacuna OFF;

DECLARE @AdminPassword varchar(200)=CONVERT(varchar(200),HASHBYTES('SHA1','$(TestAdminPassword)'),0);
DECLARE @TeacherPassword varchar(200)=CONVERT(varchar(200),HASHBYTES('SHA1','$(TestTeacherPassword)'),0);
DECLARE @StudentPassword varchar(200)=CONVERT(varchar(200),HASHBYTES('SHA1','$(TestStudentPassword)'),0);

SET IDENTITY_INSERT dbo.Usuario ON;
INSERT dbo.Usuario(IdUsuario,Nombres,Apellidos,Username,Password,IdSede,IdTipoUsuario,Rut,IdCarrera,FechaNacimiento,IdEstado) VALUES
    (1,'Admin','Prueba Local','admin.prueba@local.test',@AdminPassword,1,3,'99.900.001-1',1,'01-01-1990',1),
    (2,'Docente','Prueba Local','docente.prueba@local.test',@TeacherPassword,1,2,'99.900.002-K',1,'01-01-1990',1),
    (3,'Docente','Prueba Universidad B','docente.b.prueba@local.test',@TeacherPassword,2,2,'99.900.003-8',2,'01-01-1990',1),
    (10,'Alumno','Prueba Uno','99999991',@StudentPassword,1,1,'99.999.991-3',1,'01-01-2000',1),
    (11,'Alumno','Prueba Dos','99999992',@StudentPassword,1,1,'99.999.992-1',1,'01-01-2000',1),
    (12,'Alumno','Prueba Tres','99999993',@StudentPassword,1,1,'99.999.993-K',1,'01-01-2000',1),
    (13,'Alumno','Prueba B Uno','99999995',@StudentPassword,2,1,'99.999.995-6',2,'01-01-2000',1),
    (14,'Alumno','Prueba B Dos','99999996',@StudentPassword,2,1,'99.999.997-2',2,'01-01-2000',1);
SET IDENTITY_INSERT dbo.Usuario OFF;

SET IDENTITY_INSERT dbo.UsuarioVacuna ON;
INSERT dbo.UsuarioVacuna(IdUsuarioVacuna,IdVacuna,IdUsuario,Fecha,Numero,Observacion) VALUES
    (1,1,10,'2016-10-25',1,'Dato ficticio'),
    (2,1,11,'2015-12-21',1,'Dato ficticio'),
    (3,2,11,'2016-01-21',2,'Dato ficticio'),
    (4,1,12,'2015-08-19',1,'Dato ficticio'),
    (5,2,12,'2015-09-21',2,'Dato ficticio'),
    (6,3,12,'2016-02-22',3,'Dato ficticio'),
    (7,1,13,'2016-10-25',1,'Dato ficticio');
SET IDENTITY_INSERT dbo.UsuarioVacuna OFF;

COMMIT TRANSACTION;
GO
