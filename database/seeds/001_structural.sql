SET XACT_ABORT ON;
GO
BEGIN TRANSACTION;

INSERT dbo.Estado(IdEstado,Nombre) VALUES
    (1,'Publicado'),
    (2,'Eliminado'),
    (3,'Removido');

SET IDENTITY_INSERT dbo.UsuarioTipo ON;
INSERT dbo.UsuarioTipo(IdTipoUsuario,Tipo) VALUES
    (1,'Alumno'),
    (2,'Docente'),
    (3,'Administrador');
SET IDENTITY_INSERT dbo.UsuarioTipo OFF;

COMMIT TRANSACTION;
GO
