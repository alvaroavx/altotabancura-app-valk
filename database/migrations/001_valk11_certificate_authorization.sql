/* Valk 1.1 - paquete estructural consolidado 1.1.0-certificate-authorization.1
 * Requiere SQL Server 2016 SP3+, compatibilidad 130+ y ejecución como sysadmin/db_owner.
 * La cuenta de aplicación sólo requiere CONNECT y EXECUTE.
 */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

DECLARE @SchemaVersion varchar(64)='1.1.0-certificate-authorization.1', @InstalledVersion varchar(64);
IF TRY_CONVERT(int,SERVERPROPERTY('ProductMajorVersion'))<13 THROW 51100,'Valk 1.1 requiere SQL Server 2016 o superior.',1;
IF (SELECT compatibility_level FROM sys.databases WHERE database_id=DB_ID())<130 THROW 51101,'Valk 1.1 requiere nivel de compatibilidad 130 o superior.',1;
IF IS_SRVROLEMEMBER('sysadmin')<>1 AND IS_MEMBER('db_owner')<>1 THROW 51102,'La instalación requiere sysadmin o db_owner.',1;
SELECT @InstalledVersion=CONVERT(varchar(64),value) FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Valk11.CertificateAuthorization.SchemaVersion';
IF @InstalledVersion IS NOT NULL AND @InstalledVersion<>@SchemaVersion THROW 51103,'Existe otra versión del esquema Valk 1.1.',1;
IF @InstalledVersion=@SchemaVersion AND(OBJECT_ID(N'dbo.ValkCertificateDocument',N'U') IS NULL OR OBJECT_ID(N'dbo.ValkCertificateDocumentUser',N'U') IS NULL)
 THROW 51115,'El marcador Valk 1.1 existe pero faltan tablas; detenga la instalación e investigue pérdida de datos.',1;
IF OBJECT_ID(N'dbo.Usuario',N'U') IS NULL OR OBJECT_ID(N'dbo.Sede',N'U') IS NULL OR OBJECT_ID(N'dbo.Certificado',N'U') IS NULL
 THROW 51104,'Faltan tablas legadas requeridas: Usuario, Sede o Certificado.',1;
IF COL_LENGTH(N'dbo.Usuario',N'IdUsuario') IS NULL OR COL_LENGTH(N'dbo.Usuario',N'IdTipoUsuario') IS NULL
 OR COL_LENGTH(N'dbo.Usuario',N'IdSede') IS NULL OR COL_LENGTH(N'dbo.Usuario',N'IdEstado') IS NULL OR COL_LENGTH(N'dbo.Usuario',N'Rut') IS NULL
 OR COL_LENGTH(N'dbo.Sede',N'IdSede') IS NULL OR COL_LENGTH(N'dbo.Sede',N'IdUniversidad') IS NULL
 OR COL_LENGTH(N'dbo.Certificado',N'IdUsuario') IS NULL OR COL_LENGTH(N'dbo.Certificado',N'Hash') IS NULL
 OR COL_LENGTH(N'dbo.Certificado',N'FechaGenerado') IS NULL OR COL_LENGTH(N'dbo.Certificado',N'URL') IS NULL
 THROW 51105,'El esquema legado no contiene las columnas requeridas por Valk 1.1.',1;
IF EXISTS(
 SELECT e.TableName,e.ColumnName FROM(VALUES
  (N'Usuario',N'IdUsuario',N'int',4),(N'Usuario',N'IdTipoUsuario',N'int',4),(N'Usuario',N'IdSede',N'int',4),
  (N'Usuario',N'IdEstado',N'int',4),(N'Usuario',N'Rut',N'varchar',15),(N'Sede',N'IdSede',N'int',4),
  (N'Sede',N'IdUniversidad',N'int',4),(N'Certificado',N'IdUsuario',N'int',4),(N'Certificado',N'Hash',N'varchar',50),
  (N'Certificado',N'FechaGenerado',N'datetime',8),(N'Certificado',N'URL',N'varchar',200)
 )e(TableName,ColumnName,TypeName,MaxLength)
 LEFT JOIN(SELECT OBJECT_NAME(c.object_id) TableName,c.name ColumnName,t.name TypeName,c.max_length MaxLength
  FROM sys.columns c JOIN sys.types t ON t.user_type_id=c.user_type_id
  WHERE c.object_id IN(OBJECT_ID(N'dbo.Usuario'),OBJECT_ID(N'dbo.Sede'),OBJECT_ID(N'dbo.Certificado')))a
 ON a.TableName=e.TableName AND a.ColumnName=e.ColumnName
 WHERE a.ColumnName IS NULL OR a.TypeName<>e.TypeName OR a.MaxLength<>e.MaxLength)
 THROW 51116,'El tipo de una columna legada requerida no coincide con el contrato validado.',1;
IF OBJECT_ID(N'dbo.ValkCertificateDocument') IS NOT NULL AND OBJECT_ID(N'dbo.ValkCertificateDocument',N'U') IS NULL
 THROW 51106,'dbo.ValkCertificateDocument existe con un tipo incompatible.',1;
IF OBJECT_ID(N'dbo.ValkCertificateDocumentUser') IS NOT NULL AND OBJECT_ID(N'dbo.ValkCertificateDocumentUser',N'U') IS NULL
 THROW 51107,'dbo.ValkCertificateDocumentUser existe con un tipo incompatible.',1;
GO

BEGIN TRY
 BEGIN TRANSACTION;
 IF OBJECT_ID(N'dbo.ValkCertificateDocument',N'U') IS NULL
  CREATE TABLE dbo.ValkCertificateDocument(
   IdDocument bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_ValkCertificateDocument PRIMARY KEY,
   PublicId varchar(64) NOT NULL,
   PhysicalName varchar(200) NOT NULL,
   DownloadName varchar(200) NOT NULL,
   DocumentType varchar(20) NOT NULL,
   IdActor int NOT NULL,
   Status varchar(10) NOT NULL,
   CreatedAt datetime2(0) NOT NULL CONSTRAINT DF_ValkCertificateDocument_CreatedAt DEFAULT SYSUTCDATETIME(),
   CompletedAt datetime2(0) NULL,
   CONSTRAINT UQ_ValkCertificateDocument_PublicId UNIQUE(PublicId),
   CONSTRAINT UQ_ValkCertificateDocument_PhysicalName UNIQUE(PhysicalName),
   CONSTRAINT CK_ValkCertificateDocument_PublicId CHECK(LEN(PublicId)=32 AND PublicId COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9a-f]%'),
   CONSTRAINT CK_ValkCertificateDocument_Type CHECK(DocumentType IN('individual','multiple','table')),
   CONSTRAINT CK_ValkCertificateDocument_Status CHECK(Status IN('Pending','Ready','Failed')),
   CONSTRAINT FK_ValkCertificateDocument_Actor FOREIGN KEY(IdActor) REFERENCES dbo.Usuario(IdUsuario));

 IF OBJECT_ID(N'dbo.ValkCertificateDocumentUser',N'U') IS NULL
  CREATE TABLE dbo.ValkCertificateDocumentUser(
   IdDocument bigint NOT NULL,
   IdUsuario int NOT NULL,
   CONSTRAINT PK_ValkCertificateDocumentUser PRIMARY KEY(IdDocument,IdUsuario),
   CONSTRAINT FK_ValkCertificateDocumentUser_Document FOREIGN KEY(IdDocument) REFERENCES dbo.ValkCertificateDocument(IdDocument),
   CONSTRAINT FK_ValkCertificateDocumentUser_Usuario FOREIGN KEY(IdUsuario) REFERENCES dbo.Usuario(IdUsuario));

 IF OBJECT_ID(N'dbo.CK_ValkCertificateDocument_PublicId',N'C') IS NULL
 BEGIN
  IF EXISTS(SELECT 1 FROM dbo.ValkCertificateDocument WHERE LEN(PublicId)<>32 OR PublicId COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9a-f]%')
   THROW 51108,'Hay PublicId incompatibles; no se modificaron datos.',1;
  ALTER TABLE dbo.ValkCertificateDocument WITH CHECK ADD CONSTRAINT CK_ValkCertificateDocument_PublicId
   CHECK(LEN(PublicId)=32 AND PublicId COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9a-f]%');
 END;
 COMMIT;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK;
 THROW;
END CATCH;
GO

/* Una tabla previa se acepta sólo si coincide exactamente con el contrato aprobado. */
IF EXISTS(
 SELECT e.ColumnName FROM(VALUES
  (N'IdDocument',N'bigint',8,0,1),(N'PublicId',N'varchar',64,0,0),(N'PhysicalName',N'varchar',200,0,0),
  (N'DownloadName',N'varchar',200,0,0),(N'DocumentType',N'varchar',20,0,0),(N'IdActor',N'int',4,0,0),
  (N'Status',N'varchar',10,0,0),(N'CreatedAt',N'datetime2',6,0,0),(N'CompletedAt',N'datetime2',6,1,0)
 )e(ColumnName,TypeName,MaxLength,IsNullable,IsIdentity)
 LEFT JOIN(SELECT c.name ColumnName,t.name TypeName,c.max_length MaxLength,c.is_nullable IsNullable,c.is_identity IsIdentity
  FROM sys.columns c JOIN sys.types t ON t.user_type_id=c.user_type_id WHERE c.object_id=OBJECT_ID(N'dbo.ValkCertificateDocument'))a
 ON a.ColumnName=e.ColumnName WHERE a.ColumnName IS NULL OR a.TypeName<>e.TypeName OR a.MaxLength<>e.MaxLength OR a.IsNullable<>e.IsNullable OR a.IsIdentity<>e.IsIdentity)
 OR(SELECT COUNT(*) FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.ValkCertificateDocument'))<>9
 THROW 51109,'dbo.ValkCertificateDocument no coincide con el contrato Valk 1.1.',1;
IF EXISTS(
 SELECT e.ColumnName FROM(VALUES(N'IdDocument',N'bigint',8,0),(N'IdUsuario',N'int',4,0))e(ColumnName,TypeName,MaxLength,IsNullable)
 LEFT JOIN(SELECT c.name ColumnName,t.name TypeName,c.max_length MaxLength,c.is_nullable IsNullable
  FROM sys.columns c JOIN sys.types t ON t.user_type_id=c.user_type_id WHERE c.object_id=OBJECT_ID(N'dbo.ValkCertificateDocumentUser'))a
 ON a.ColumnName=e.ColumnName WHERE a.ColumnName IS NULL OR a.TypeName<>e.TypeName OR a.MaxLength<>e.MaxLength OR a.IsNullable<>e.IsNullable)
 OR(SELECT COUNT(*) FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.ValkCertificateDocumentUser'))<>2
 THROW 51110,'dbo.ValkCertificateDocumentUser no coincide con el contrato Valk 1.1.',1;
IF NOT EXISTS(SELECT 1 FROM sys.key_constraints WHERE name=N'PK_ValkCertificateDocument' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocument') AND type='PK')
 OR NOT EXISTS(SELECT 1 FROM sys.key_constraints WHERE name=N'UQ_ValkCertificateDocument_PublicId' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocument') AND type='UQ')
 OR NOT EXISTS(SELECT 1 FROM sys.key_constraints WHERE name=N'UQ_ValkCertificateDocument_PhysicalName' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocument') AND type='UQ')
 OR NOT EXISTS(SELECT 1 FROM sys.key_constraints WHERE name=N'PK_ValkCertificateDocumentUser' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocumentUser') AND type='PK')
 THROW 51111,'Faltan claves primarias o restricciones únicas de Valk 1.1.',1;
IF EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id IN(OBJECT_ID(N'dbo.ValkCertificateDocument'),OBJECT_ID(N'dbo.ValkCertificateDocumentUser')) AND(is_disabled=1 OR is_not_trusted=1))
 OR NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE name=N'CK_ValkCertificateDocument_PublicId' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocument'))
 OR NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE name=N'CK_ValkCertificateDocument_Type' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocument'))
 OR NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE name=N'CK_ValkCertificateDocument_Status' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocument'))
 THROW 51112,'Faltan restricciones CHECK confiables de Valk 1.1.',1;
IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id IN(OBJECT_ID(N'dbo.ValkCertificateDocument'),OBJECT_ID(N'dbo.ValkCertificateDocumentUser')) AND(is_disabled=1 OR is_not_trusted=1))
 OR NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name=N'FK_ValkCertificateDocument_Actor' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocument') AND referenced_object_id=OBJECT_ID(N'dbo.Usuario'))
 OR NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name=N'FK_ValkCertificateDocumentUser_Document' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocumentUser') AND referenced_object_id=OBJECT_ID(N'dbo.ValkCertificateDocument'))
 OR NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name=N'FK_ValkCertificateDocumentUser_Usuario' AND parent_object_id=OBJECT_ID(N'dbo.ValkCertificateDocumentUser') AND referenced_object_id=OBJECT_ID(N'dbo.Usuario'))
 THROW 51113,'Faltan claves foráneas confiables de Valk 1.1.',1;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_AutorizarUsuarios @IdActor int,@IdsUsuario varchar(max)
AS
BEGIN
 SET NOCOUNT ON;
 IF @IdsUsuario IS NULL OR LEN(@IdsUsuario)=0 OR @IdsUsuario COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9,]%'
  OR LEFT(@IdsUsuario,1)=',' OR RIGHT(@IdsUsuario,1)=',' OR @IdsUsuario LIKE '%,,%' THROW 51000,'Conjunto de usuarios inválido.',1;
 DECLARE @TipoActor int,@UniversidadActor int,@Esperados int=1+LEN(@IdsUsuario)-LEN(REPLACE(@IdsUsuario,',',''));
 SELECT @TipoActor=a.IdTipoUsuario,@UniversidadActor=s.IdUniversidad FROM dbo.Usuario a LEFT JOIN dbo.Sede s ON s.IdSede=a.IdSede WHERE a.IdUsuario=@IdActor AND a.IdEstado=1;
 DECLARE @Objetivos TABLE(IdUsuario int PRIMARY KEY);
 INSERT @Objetivos SELECT DISTINCT TRY_CONVERT(int,value) FROM STRING_SPLIT(@IdsUsuario,',') WHERE TRY_CONVERT(int,value) IS NOT NULL;
 IF(SELECT COUNT(*) FROM @Objetivos)<>@Esperados THROW 51000,'Conjunto de usuarios inválido.',1;
 SELECT o.IdUsuario,CONVERT(bit,IIF(u.IdUsuario IS NULL,0,1)) Existe,
  CONVERT(bit,CASE WHEN u.IdUsuario IS NULL OR u.IdTipoUsuario<>1 OR u.IdEstado<>1 THEN 0 WHEN @TipoActor=3 THEN 1
   WHEN @TipoActor=2 AND su.IdUniversidad=@UniversidadActor THEN 1 WHEN @TipoActor=1 AND u.IdUsuario=@IdActor THEN 1 ELSE 0 END) Autorizado,
  (SELECT COUNT(*) FROM dbo.UsuarioVacuna uv WHERE uv.IdUsuario=o.IdUsuario) Vacunas
 FROM @Objetivos o LEFT JOIN dbo.Usuario u ON u.IdUsuario=o.IdUsuario LEFT JOIN dbo.Sede su ON su.IdSede=u.IdSede ORDER BY o.IdUsuario;
END;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_CertificadoIniciar
 @IdActor int,@IdsUsuario varchar(max),@PublicId varchar(64),@PhysicalName varchar(200),@DownloadName varchar(200),@DocumentType varchar(20)
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  IF @IdsUsuario IS NULL OR LEN(@IdsUsuario)=0 OR @IdsUsuario COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9,]%'
   OR LEFT(@IdsUsuario,1)=',' OR RIGHT(@IdsUsuario,1)=',' OR @IdsUsuario LIKE '%,,%' THROW 51001,'Solicitud inválida.',1;
  IF @PublicId IS NULL OR LEN(@PublicId)<>32 OR @PublicId COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9a-f]%'
   OR NULLIF(@PhysicalName,'') IS NULL OR NULLIF(@DownloadName,'') IS NULL OR @PhysicalName LIKE '%/%' OR @PhysicalName LIKE '%\%'
   OR @DocumentType NOT IN('individual','multiple','table') THROW 51001,'Solicitud inválida.',1;
  DECLARE @TipoActor int,@UniversidadActor int,@Esperados int=1+LEN(@IdsUsuario)-LEN(REPLACE(@IdsUsuario,',',''));
  SELECT @TipoActor=a.IdTipoUsuario,@UniversidadActor=s.IdUniversidad FROM dbo.Usuario a WITH(UPDLOCK,HOLDLOCK)
   LEFT JOIN dbo.Sede s ON s.IdSede=a.IdSede WHERE a.IdUsuario=@IdActor AND a.IdEstado=1;
  DECLARE @Objetivos TABLE(IdUsuario int PRIMARY KEY);
  INSERT @Objetivos SELECT DISTINCT TRY_CONVERT(int,value) FROM STRING_SPLIT(@IdsUsuario,',') WHERE TRY_CONVERT(int,value) IS NOT NULL;
  IF @TipoActor IS NULL OR(SELECT COUNT(*) FROM @Objetivos)<>@Esperados THROW 51001,'Solicitud inválida.',1;
  IF @TipoActor=1 AND(@DocumentType<>'individual' OR @Esperados<>1) THROW 51002,'Operación no autorizada.',1;
  IF EXISTS(SELECT 1 FROM @Objetivos o LEFT JOIN dbo.Usuario u WITH(UPDLOCK,HOLDLOCK) ON u.IdUsuario=o.IdUsuario LEFT JOIN dbo.Sede s ON s.IdSede=u.IdSede
   WHERE u.IdUsuario IS NULL OR u.IdTipoUsuario<>1 OR u.IdEstado<>1 OR NOT(@TipoActor=3 OR(@TipoActor=2 AND s.IdUniversidad=@UniversidadActor) OR(@TipoActor=1 AND u.IdUsuario=@IdActor)))
   THROW 51003,'Operación no autorizada.',1;
  INSERT dbo.ValkCertificateDocument(PublicId,PhysicalName,DownloadName,DocumentType,IdActor,Status)
   VALUES(@PublicId,@PhysicalName,@DownloadName,@DocumentType,@IdActor,'Pending');
  DECLARE @IdDocument bigint=SCOPE_IDENTITY();
  INSERT dbo.ValkCertificateDocumentUser(IdDocument,IdUsuario) SELECT @IdDocument,IdUsuario FROM @Objetivos;
  COMMIT; SELECT @IdDocument IdDocument,@PublicId PublicId;
 END TRY
 BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; THROW; END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_CertificadoCompletar @IdDocument bigint,@IdActor int
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @TipoActor int,@UniversidadActor int,@PhysicalName varchar(200);
  SELECT @TipoActor=a.IdTipoUsuario,@UniversidadActor=s.IdUniversidad FROM dbo.Usuario a WITH(UPDLOCK,HOLDLOCK)
   LEFT JOIN dbo.Sede s ON s.IdSede=a.IdSede WHERE a.IdUsuario=@IdActor AND a.IdEstado=1;
  SELECT @PhysicalName=PhysicalName FROM dbo.ValkCertificateDocument WITH(UPDLOCK,HOLDLOCK)
   WHERE IdDocument=@IdDocument AND IdActor=@IdActor AND Status='Pending';
  IF @TipoActor IS NULL OR @PhysicalName IS NULL THROW 51004,'Documento no disponible.',1;
  IF EXISTS(SELECT 1 FROM dbo.ValkCertificateDocumentUser du LEFT JOIN dbo.Usuario u WITH(UPDLOCK,HOLDLOCK) ON u.IdUsuario=du.IdUsuario
   LEFT JOIN dbo.Sede s ON s.IdSede=u.IdSede WHERE du.IdDocument=@IdDocument AND(u.IdUsuario IS NULL OR u.IdTipoUsuario<>1 OR u.IdEstado<>1
    OR NOT(@TipoActor=3 OR(@TipoActor=2 AND s.IdUniversidad=@UniversidadActor) OR(@TipoActor=1 AND u.IdUsuario=@IdActor))))
   THROW 51005,'La autorización cambió.',1;
  INSERT dbo.Certificado(IdUsuario,Hash,FechaGenerado,URL)
   SELECT du.IdUsuario,LOWER(CONVERT(varchar(32),HASHBYTES('MD5',ISNULL(u.Rut,'')),2)),GETDATE(),@PhysicalName
   FROM dbo.ValkCertificateDocumentUser du JOIN dbo.Usuario u ON u.IdUsuario=du.IdUsuario WHERE du.IdDocument=@IdDocument;
  UPDATE dbo.ValkCertificateDocument SET Status='Ready',CompletedAt=SYSUTCDATETIME() WHERE IdDocument=@IdDocument;
  COMMIT;
 END TRY
 BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; THROW; END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_CertificadoFallar @IdDocument bigint,@IdActor int
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  UPDATE dbo.ValkCertificateDocument WITH(UPDLOCK) SET Status='Failed',CompletedAt=SYSUTCDATETIME()
   WHERE IdDocument=@IdDocument AND IdActor=@IdActor AND Status='Pending';
  COMMIT;
 END TRY
 BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; THROW; END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_CertificadoDescargar @PublicId varchar(64),@IdActor int
AS
BEGIN
 SET NOCOUNT ON; DECLARE @TipoActor int,@UniversidadActor int,@IdDocument bigint;
 IF @PublicId IS NULL OR LEN(@PublicId)<>32 OR @PublicId COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9a-f]%' RETURN;
 SELECT @TipoActor=a.IdTipoUsuario,@UniversidadActor=s.IdUniversidad FROM dbo.Usuario a LEFT JOIN dbo.Sede s ON s.IdSede=a.IdSede
  WHERE a.IdUsuario=@IdActor AND a.IdEstado=1;
 SELECT @IdDocument=IdDocument FROM dbo.ValkCertificateDocument WHERE PublicId=@PublicId AND Status='Ready';
 IF @TipoActor IS NULL OR @IdDocument IS NULL RETURN;
 IF EXISTS(SELECT 1 FROM dbo.ValkCertificateDocumentUser du LEFT JOIN dbo.Usuario u ON u.IdUsuario=du.IdUsuario LEFT JOIN dbo.Sede s ON s.IdSede=u.IdSede
  WHERE du.IdDocument=@IdDocument AND(u.IdUsuario IS NULL OR u.IdTipoUsuario<>1 OR u.IdEstado<>1
   OR NOT(@TipoActor=3 OR(@TipoActor=2 AND s.IdUniversidad=@UniversidadActor) OR(@TipoActor=1 AND u.IdUsuario=@IdActor)))) RETURN;
 SELECT d.PhysicalName,d.DownloadName,d.DocumentType FROM dbo.ValkCertificateDocument d
 WHERE d.IdDocument=@IdDocument AND EXISTS(
  SELECT 1 FROM dbo.ValkCertificateDocumentUser du WHERE du.IdDocument=d.IdDocument);
END;
GO

IF OBJECT_ID(N'dbo.spValk11_AutorizarUsuarios',N'P') IS NULL OR OBJECT_ID(N'dbo.spValk11_CertificadoIniciar',N'P') IS NULL
 OR OBJECT_ID(N'dbo.spValk11_CertificadoCompletar',N'P') IS NULL OR OBJECT_ID(N'dbo.spValk11_CertificadoFallar',N'P') IS NULL
 OR OBJECT_ID(N'dbo.spValk11_CertificadoDescargar',N'P') IS NULL THROW 51114,'No se instalaron los cinco procedimientos Valk 1.1.',1;
DBCC CHECKCONSTRAINTS(N'dbo.ValkCertificateDocument') WITH ALL_CONSTRAINTS,NO_INFOMSGS;
DBCC CHECKCONSTRAINTS(N'dbo.ValkCertificateDocumentUser') WITH ALL_CONSTRAINTS,NO_INFOMSGS;
DECLARE @SchemaVersion varchar(64)='1.1.0-certificate-authorization.1';
IF EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Valk11.CertificateAuthorization.SchemaVersion')
 EXEC sys.sp_updateextendedproperty @name=N'AVX.Valk11.CertificateAuthorization.SchemaVersion',@value=@SchemaVersion;
ELSE EXEC sys.sp_addextendedproperty @name=N'AVX.Valk11.CertificateAuthorization.SchemaVersion',@value=@SchemaVersion;
SELECT @SchemaVersion InstalledSchemaVersion;
GO
