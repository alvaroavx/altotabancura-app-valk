CREATE NONCLUSTERED INDEX IX_Usuario
    ON dbo.Usuario (Username ASC);
GO

CREATE NONCLUSTERED INDEX [IX-Usuario-TipoUsuario]
    ON dbo.Usuario (IdTipoUsuario ASC)
    INCLUDE (IdUsuario,Nombres,Apellidos,Username,Password,IdSede,Rut,IdCarrera,FechaNacimiento,IdEstado);
GO

CREATE NONCLUSTERED INDEX IX_UsuarioVacuna
    ON dbo.UsuarioVacuna (IdUsuario ASC);
GO
