SET XACT_ABORT ON;
GO

IF OBJECT_ID('dbo.ValkCertificateDocument', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ValkCertificateDocument (
        IdDocument bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_ValkCertificateDocument PRIMARY KEY,
        PublicId varchar(64) NOT NULL,
        PhysicalName varchar(200) NOT NULL,
        DownloadName varchar(200) NOT NULL,
        DocumentType varchar(20) NOT NULL,
        IdActor int NOT NULL,
        Status varchar(10) NOT NULL,
        CreatedAt datetime2(0) NOT NULL CONSTRAINT DF_ValkCertificateDocument_CreatedAt DEFAULT SYSUTCDATETIME(),
        CompletedAt datetime2(0) NULL,
        CONSTRAINT UQ_ValkCertificateDocument_PublicId UNIQUE (PublicId),
        CONSTRAINT UQ_ValkCertificateDocument_PhysicalName UNIQUE (PhysicalName),
        CONSTRAINT CK_ValkCertificateDocument_Type CHECK (DocumentType IN ('individual','multiple','table')),
        CONSTRAINT CK_ValkCertificateDocument_Status CHECK (Status IN ('Pending','Ready','Failed')),
        CONSTRAINT FK_ValkCertificateDocument_Actor FOREIGN KEY (IdActor) REFERENCES dbo.Usuario(IdUsuario)
    );
    CREATE TABLE dbo.ValkCertificateDocumentUser (
        IdDocument bigint NOT NULL,
        IdUsuario int NOT NULL,
        CONSTRAINT PK_ValkCertificateDocumentUser PRIMARY KEY (IdDocument, IdUsuario),
        CONSTRAINT FK_ValkCertificateDocumentUser_Document FOREIGN KEY (IdDocument) REFERENCES dbo.ValkCertificateDocument(IdDocument),
        CONSTRAINT FK_ValkCertificateDocumentUser_Usuario FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario(IdUsuario)
    );
END;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_AutorizarUsuarios @IdActor int, @IdsUsuario varchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @TipoActor int, @UniversidadActor int;
    SELECT @TipoActor=a.IdTipoUsuario, @UniversidadActor=s.IdUniversidad FROM dbo.Usuario a
    LEFT JOIN dbo.Sede s ON s.IdSede=a.IdSede WHERE a.IdUsuario=@IdActor AND a.IdEstado=1;
    DECLARE @Objetivos TABLE (IdUsuario int PRIMARY KEY);
    INSERT @Objetivos SELECT DISTINCT TRY_CONVERT(int,value) FROM STRING_SPLIT(@IdsUsuario,',') WHERE TRY_CONVERT(int,value) IS NOT NULL;
    SELECT o.IdUsuario, CONVERT(bit,IIF(u.IdUsuario IS NULL,0,1)) Existe,
      CONVERT(bit,CASE WHEN u.IdUsuario IS NULL OR u.IdTipoUsuario<>1 OR u.IdEstado<>1 THEN 0
        WHEN @TipoActor=3 THEN 1 WHEN @TipoActor=2 AND su.IdUniversidad=@UniversidadActor THEN 1
        WHEN @TipoActor=1 AND u.IdUsuario=@IdActor THEN 1 ELSE 0 END) Autorizado,
      (SELECT COUNT(*) FROM dbo.UsuarioVacuna uv WHERE uv.IdUsuario=o.IdUsuario) Vacunas
    FROM @Objetivos o LEFT JOIN dbo.Usuario u ON u.IdUsuario=o.IdUsuario LEFT JOIN dbo.Sede su ON su.IdSede=u.IdSede
    ORDER BY o.IdUsuario;
END;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_CertificadoIniciar
 @IdActor int,@IdsUsuario varchar(max),@PublicId varchar(64),@PhysicalName varchar(200),@DownloadName varchar(200),@DocumentType varchar(20)
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 DECLARE @TipoActor int,@UniversidadActor int;
 SELECT @TipoActor=a.IdTipoUsuario,@UniversidadActor=s.IdUniversidad FROM dbo.Usuario a LEFT JOIN dbo.Sede s ON s.IdSede=a.IdSede
 WHERE a.IdUsuario=@IdActor AND a.IdEstado=1;
 DECLARE @Objetivos TABLE(IdUsuario int PRIMARY KEY);
 INSERT @Objetivos SELECT DISTINCT TRY_CONVERT(int,value) FROM STRING_SPLIT(@IdsUsuario,',') WHERE TRY_CONVERT(int,value) IS NOT NULL;
 IF @TipoActor IS NULL OR NOT EXISTS(SELECT 1 FROM @Objetivos) THROW 51001,'Solicitud inválida.',1;
 IF @TipoActor=1 AND (@DocumentType<>'individual' OR (SELECT COUNT(*) FROM @Objetivos)<>1) THROW 51002,'Operación no autorizada.',1;
 IF EXISTS(SELECT 1 FROM @Objetivos o LEFT JOIN dbo.Usuario u ON u.IdUsuario=o.IdUsuario LEFT JOIN dbo.Sede s ON s.IdSede=u.IdSede
   WHERE u.IdUsuario IS NULL OR u.IdTipoUsuario<>1 OR u.IdEstado<>1 OR NOT(@TipoActor=3 OR (@TipoActor=2 AND s.IdUniversidad=@UniversidadActor) OR (@TipoActor=1 AND u.IdUsuario=@IdActor)))
   THROW 51003,'Operación no autorizada.',1;
 BEGIN TRANSACTION;
 INSERT dbo.ValkCertificateDocument(PublicId,PhysicalName,DownloadName,DocumentType,IdActor,Status)
 VALUES(@PublicId,@PhysicalName,@DownloadName,@DocumentType,@IdActor,'Pending');
 DECLARE @IdDocument bigint=SCOPE_IDENTITY();
 INSERT dbo.ValkCertificateDocumentUser SELECT @IdDocument,IdUsuario FROM @Objetivos;
 COMMIT;
 SELECT @IdDocument IdDocument,@PublicId PublicId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_CertificadoCompletar @IdDocument bigint,@IdActor int
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON; BEGIN TRANSACTION;
 DECLARE @TipoActor int,@UniversidadActor int,@PhysicalName varchar(200);
 SELECT @TipoActor=a.IdTipoUsuario,@UniversidadActor=s.IdUniversidad FROM dbo.Usuario a LEFT JOIN dbo.Sede s ON s.IdSede=a.IdSede
 WHERE a.IdUsuario=@IdActor AND a.IdEstado=1;
 SELECT @PhysicalName=PhysicalName FROM dbo.ValkCertificateDocument WITH(UPDLOCK,HOLDLOCK)
 WHERE IdDocument=@IdDocument AND IdActor=@IdActor AND Status='Pending';
 IF @PhysicalName IS NULL THROW 51004,'Documento no disponible.',1;
 IF EXISTS(SELECT 1 FROM dbo.ValkCertificateDocumentUser du JOIN dbo.Usuario u ON u.IdUsuario=du.IdUsuario LEFT JOIN dbo.Sede s ON s.IdSede=u.IdSede
   WHERE du.IdDocument=@IdDocument AND NOT(@TipoActor=3 OR (@TipoActor=2 AND s.IdUniversidad=@UniversidadActor) OR (@TipoActor=1 AND u.IdUsuario=@IdActor)))
   THROW 51005,'La autorización cambió.',1;
 INSERT dbo.Certificado(IdUsuario,Hash,FechaGenerado,URL)
 SELECT du.IdUsuario,LOWER(CONVERT(varchar(32),HASHBYTES('MD5',ISNULL(u.Rut,'')),2)),GETDATE(),@PhysicalName
 FROM dbo.ValkCertificateDocumentUser du JOIN dbo.Usuario u ON u.IdUsuario=du.IdUsuario WHERE du.IdDocument=@IdDocument;
 UPDATE dbo.ValkCertificateDocument SET Status='Ready',CompletedAt=SYSUTCDATETIME() WHERE IdDocument=@IdDocument;
 COMMIT;
END;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_CertificadoFallar @IdDocument bigint,@IdActor int
AS
BEGIN
 SET NOCOUNT ON; UPDATE dbo.ValkCertificateDocument SET Status='Failed',CompletedAt=SYSUTCDATETIME()
 WHERE IdDocument=@IdDocument AND IdActor=@IdActor AND Status='Pending';
END;
GO

CREATE OR ALTER PROCEDURE dbo.spValk11_CertificadoDescargar @PublicId varchar(64),@IdActor int
AS
BEGIN
 SET NOCOUNT ON; DECLARE @TipoActor int,@UniversidadActor int,@IdDocument bigint;
 SELECT @TipoActor=a.IdTipoUsuario,@UniversidadActor=s.IdUniversidad FROM dbo.Usuario a LEFT JOIN dbo.Sede s ON s.IdSede=a.IdSede
 WHERE a.IdUsuario=@IdActor AND a.IdEstado=1;
 SELECT @IdDocument=IdDocument FROM dbo.ValkCertificateDocument WHERE PublicId=@PublicId AND Status='Ready';
 IF @TipoActor IS NULL OR @IdDocument IS NULL RETURN;
 IF EXISTS(SELECT 1 FROM dbo.ValkCertificateDocumentUser du JOIN dbo.Usuario u ON u.IdUsuario=du.IdUsuario LEFT JOIN dbo.Sede s ON s.IdSede=u.IdSede
  WHERE du.IdDocument=@IdDocument AND NOT(@TipoActor=3 OR (@TipoActor=2 AND s.IdUniversidad=@UniversidadActor) OR (@TipoActor=1 AND u.IdUsuario=@IdActor))) RETURN;
 SELECT PhysicalName,DownloadName,DocumentType FROM dbo.ValkCertificateDocument WHERE IdDocument=@IdDocument;
END;
GO
