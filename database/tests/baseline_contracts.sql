SET NOCOUNT ON;
SET XACT_ABORT ON;

IF (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped=0)<>10 THROW 52200,'Cantidad inesperada de tablas.',1;
IF (SELECT COUNT(*) FROM sys.procedures WHERE is_ms_shipped=0)<>38 THROW 52201,'Cantidad inesperada de procedimientos.',1;
IF (SELECT COUNT(*) FROM sys.objects WHERE is_ms_shipped=0 AND type IN('FN','IF','TF'))<>4 THROW 52202,'Cantidad inesperada de funciones.',1;
IF EXISTS(SELECT 1 FROM sys.objects WHERE name LIKE N'ValkCertificate%' OR name LIKE N'spValk11[_]%') THROW 52203,'La línea base original contiene objetos Valk 1.1.',1;
IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1) THROW 52204,'Hay claves foráneas no confiables.',1;
IF (SELECT compatibility_level FROM sys.databases WHERE database_id=DB_ID())<>130 THROW 52205,'Nivel de compatibilidad inesperado.',1;
IF CONVERT(sysname,DATABASEPROPERTYEX(DB_NAME(),'Collation'))<>N'Modern_Spanish_CI_AS' THROW 52206,'Collation inesperada.',1;

IF NOT EXISTS(SELECT 1 FROM dbo.Estado WHERE IdEstado=1 AND Nombre='Publicado') THROW 52207,'Falta catálogo Estado.',1;
IF NOT EXISTS(SELECT 1 FROM dbo.UsuarioTipo WHERE IdTipoUsuario=1 AND Tipo='Alumno') THROW 52208,'Falta catálogo UsuarioTipo.',1;
IF (SELECT COUNT(*) FROM dbo.Usuario)<>8 OR (SELECT COUNT(*) FROM dbo.UsuarioVacuna)<>7 THROW 52209,'Fixtures incompletos.',1;

DECLARE @Login TABLE(IdUsuario int,Username varchar(50),IdTipoUsuario int,IdUniversidad int);
INSERT @Login EXEC dbo.spRec_Usuario_Autentificar @Usuario='99999991',@Clave='$(TestStudentPassword)';
IF NOT EXISTS(SELECT 1 FROM @Login WHERE Username='99999991' AND IdTipoUsuario=1 AND IdUniversidad=1) THROW 52210,'Login alumno ficticio falló.',1;
DELETE FROM @Login;
INSERT @Login EXEC dbo.spRec_Usuario_Autentificar @Usuario='docente.prueba@local.test',@Clave='$(TestTeacherPassword)';
IF NOT EXISTS(SELECT 1 FROM @Login WHERE IdTipoUsuario=2 AND IdUniversidad=1) THROW 52211,'Login docente ficticio falló.',1;
DELETE FROM @Login;
INSERT @Login EXEC dbo.spRec_Usuario_Autentificar @Usuario='admin.prueba@local.test',@Clave='$(TestAdminPassword)';
IF NOT EXISTS(SELECT 1 FROM @Login WHERE IdTipoUsuario=3) THROW 52212,'Login administrador ficticio falló.',1;
DELETE FROM @Login;
INSERT @Login EXEC dbo.spRec_Usuario_Autentificar @Usuario='99999991',@Clave='9999';
IF EXISTS(SELECT 1 FROM @Login) THROW 52213,'El alumno ficticio acepta una clave derivada de su RUT.',1;

IF dbo.Fn_RutToUsername('12.345.678-5')<>'12345678' THROW 52214,'Fn_RutToUsername cambió contrato.',1;
IF dbo.Fn_FormatearRut('123456785') IS NULL THROW 52215,'Fn_FormatearRut cambió contrato.',1;

DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS,NO_INFOMSGS;
SELECT 'baseline-contracts-ok' Result;
GO
