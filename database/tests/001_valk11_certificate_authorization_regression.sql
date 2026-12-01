SET NOCOUNT ON;
SET XACT_ABORT OFF;

DECLARE @Actor int=(SELECT TOP(1) IdUsuario FROM dbo.Usuario WHERE IdTipoUsuario=3 AND IdEstado=1 ORDER BY IdUsuario);
DECLARE @Student int=(SELECT TOP(1) u.IdUsuario FROM dbo.Usuario u WHERE u.IdTipoUsuario=1 AND u.IdEstado=1 AND EXISTS(SELECT 1 FROM dbo.UsuarioVacuna uv WHERE uv.IdUsuario=u.IdUsuario) ORDER BY u.IdUsuario);
IF @Actor IS NULL OR @Student IS NULL THROW 51200,'El respaldo no contiene actores suficientes para la regresión.',1;
DECLARE @StudentList varchar(20)=CONVERT(varchar(20),@Student);

DECLARE @Authorization TABLE(IdUsuario int,Existe bit,Autorizado bit,Vacunas int);
INSERT @Authorization EXEC dbo.spValk11_AutorizarUsuarios @Actor,@StudentList;
IF NOT EXISTS(SELECT 1 FROM @Authorization WHERE IdUsuario=@Student AND Existe=1 AND Autorizado=1 AND Vacunas>0)
 THROW 51201,'spValk11_AutorizarUsuarios no autorizó el caso válido.',1;

BEGIN TRY
 EXEC dbo.spValk11_AutorizarUsuarios @Actor,'1,abc';
 THROW 51202,'La frontera SQL aceptó un elemento no entero.',1;
END TRY
BEGIN CATCH
 IF ERROR_NUMBER()<>51000 THROW;
END CATCH;

DECLARE @DocumentsBefore int=(SELECT COUNT(*) FROM dbo.ValkCertificateDocument);
BEGIN TRY
 EXEC dbo.spValk11_CertificadoIniciar @Actor,'1,abc','aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa0','qa-invalid.pdf','qa-invalid.pdf','individual';
 THROW 51212,'La operación mutante aceptó un conjunto inválido.',1;
END TRY
BEGIN CATCH
 IF ERROR_NUMBER()<>51001 THROW;
END CATCH;
IF (SELECT COUNT(*) FROM dbo.ValkCertificateDocument)<>@DocumentsBefore
 THROW 51213,'El rechazo de conjunto inválido dejó un documento parcial.',1;
BEGIN TRY
 EXEC dbo.spValk11_AutorizarUsuarios @Actor,'1,1';
 THROW 51203,'La frontera SQL aceptó identificadores duplicados.',1;
END TRY
BEGIN CATCH
 IF ERROR_NUMBER()<>51000 THROW;
END CATCH;

BEGIN TRANSACTION;
BEGIN TRY
 DECLARE @Started TABLE(IdDocument bigint,PublicId varchar(64));
 INSERT @Started EXEC dbo.spValk11_CertificadoIniciar @Actor,@StudentList,'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa1','qa-complete.pdf','qa-complete.pdf','individual';
 DECLARE @Document bigint=(SELECT IdDocument FROM @Started);
 IF @Document IS NULL THROW 51204,'spValk11_CertificadoIniciar no creó el documento.',1;
 EXEC dbo.spValk11_CertificadoCompletar @Document,@Actor;
 IF NOT EXISTS(SELECT 1 FROM dbo.ValkCertificateDocument WHERE IdDocument=@Document AND Status='Ready') THROW 51205,'Completar no dejó Ready.',1;
 IF NOT EXISTS(SELECT 1 FROM dbo.Certificado WHERE IdUsuario=@Student AND URL='qa-complete.pdf') THROW 51206,'No se registró la emisión legada.',1;

 DECLARE @Download TABLE(PhysicalName varchar(200),DownloadName varchar(200),DocumentType varchar(20));
 INSERT @Download EXEC dbo.spValk11_CertificadoDescargar 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa1',@Actor;
 IF NOT EXISTS(SELECT 1 FROM @Download WHERE PhysicalName='qa-complete.pdf') THROW 51207,'Descargar no resolvió el documento.',1;

 INSERT dbo.ValkCertificateDocument(PublicId,PhysicalName,DownloadName,DocumentType,IdActor,Status)
 VALUES('aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa3','qa-orphan.pdf','qa-orphan.pdf','individual',@Actor,'Ready');
 DELETE FROM @Download;
 INSERT @Download EXEC dbo.spValk11_CertificadoDescargar 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa3',@Actor;
 IF EXISTS(SELECT 1 FROM @Download) THROW 51214,'Descargar devolvió un documento Ready sin alumnos asociados.',1;

 DELETE FROM @Started;
 INSERT @Started EXEC dbo.spValk11_CertificadoIniciar @Actor,@StudentList,'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa2','qa-failed.pdf','qa-failed.pdf','individual';
 SET @Document=(SELECT IdDocument FROM @Started);
 EXEC dbo.spValk11_CertificadoFallar @Document,@Actor;
 IF NOT EXISTS(SELECT 1 FROM dbo.ValkCertificateDocument WHERE IdDocument=@Document AND Status='Failed') THROW 51208,'Fallar no dejó Failed.',1;

 IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id IN(OBJECT_ID(N'dbo.ValkCertificateDocument'),OBJECT_ID(N'dbo.ValkCertificateDocumentUser')) AND(is_disabled=1 OR is_not_trusted=1))
  THROW 51209,'Hay claves foráneas deshabilitadas o no confiables.',1;
 ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;

EXECUTE AS USER=N'$(AppUser)';
IF HAS_PERMS_BY_NAME(N'dbo.spValk11_AutorizarUsuarios',N'OBJECT',N'EXECUTE')<>1
 OR HAS_PERMS_BY_NAME(N'dbo.spValk11_CertificadoIniciar',N'OBJECT',N'EXECUTE')<>1
 OR HAS_PERMS_BY_NAME(N'dbo.spValk11_CertificadoCompletar',N'OBJECT',N'EXECUTE')<>1
 OR HAS_PERMS_BY_NAME(N'dbo.spValk11_CertificadoFallar',N'OBJECT',N'EXECUTE')<>1
 OR HAS_PERMS_BY_NAME(N'dbo.spValk11_CertificadoDescargar',N'OBJECT',N'EXECUTE')<>1
BEGIN
 REVERT;
 THROW 51210,'La cuenta de aplicación no puede ejecutar los procedimientos.',1;
END;
BEGIN TRY
 SELECT TOP(1) IdDocument FROM dbo.ValkCertificateDocument;
 REVERT;
 THROW 51211,'La cuenta de aplicación tiene lectura directa no requerida.',1;
END TRY
BEGIN CATCH
 IF USER_NAME()=N'$(AppUser)' REVERT;
 IF ERROR_NUMBER()<>229 THROW;
END CATCH;

DBCC CHECKCONSTRAINTS(N'dbo.ValkCertificateDocument') WITH ALL_CONSTRAINTS,NO_INFOMSGS;
DBCC CHECKCONSTRAINTS(N'dbo.ValkCertificateDocumentUser') WITH ALL_CONSTRAINTS,NO_INFOMSGS;
SELECT 'sql-regression-ok' Result;
GO
