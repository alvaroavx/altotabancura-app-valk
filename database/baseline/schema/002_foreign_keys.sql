SET XACT_ABORT ON;
GO

ALTER TABLE dbo.Carrera WITH CHECK ADD CONSTRAINT FK_Carrera_Estado
    FOREIGN KEY (IdEstado) REFERENCES dbo.Estado(IdEstado);
ALTER TABLE dbo.Carrera CHECK CONSTRAINT FK_Carrera_Estado;
GO

ALTER TABLE dbo.Certificado WITH CHECK ADD CONSTRAINT FK_Certificado_Usuario
    FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario(IdUsuario)
    ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE dbo.Certificado CHECK CONSTRAINT FK_Certificado_Usuario;
GO

ALTER TABLE dbo.Sede WITH CHECK ADD CONSTRAINT FK_Sede_Estado
    FOREIGN KEY (IdEstado) REFERENCES dbo.Estado(IdEstado);
ALTER TABLE dbo.Sede CHECK CONSTRAINT FK_Sede_Estado;
GO

ALTER TABLE dbo.Sede WITH CHECK ADD CONSTRAINT FK_Sede_Universidad
    FOREIGN KEY (IdUniversidad) REFERENCES dbo.Universidad(IdUniversidad);
ALTER TABLE dbo.Sede CHECK CONSTRAINT FK_Sede_Universidad;
GO

ALTER TABLE dbo.Universidad WITH CHECK ADD CONSTRAINT FK_Universidad_Estado
    FOREIGN KEY (IdEstado) REFERENCES dbo.Estado(IdEstado);
ALTER TABLE dbo.Universidad CHECK CONSTRAINT FK_Universidad_Estado;
GO

ALTER TABLE dbo.Usuario WITH CHECK ADD CONSTRAINT FK_Usuario_Carrera
    FOREIGN KEY (IdCarrera) REFERENCES dbo.Carrera(IdCarrera);
ALTER TABLE dbo.Usuario CHECK CONSTRAINT FK_Usuario_Carrera;
GO

ALTER TABLE dbo.Usuario WITH CHECK ADD CONSTRAINT FK_Usuario_Estado
    FOREIGN KEY (IdEstado) REFERENCES dbo.Estado(IdEstado);
ALTER TABLE dbo.Usuario CHECK CONSTRAINT FK_Usuario_Estado;
GO

ALTER TABLE dbo.Usuario WITH CHECK ADD CONSTRAINT FK_Usuario_Sede
    FOREIGN KEY (IdSede) REFERENCES dbo.Sede(IdSede);
ALTER TABLE dbo.Usuario CHECK CONSTRAINT FK_Usuario_Sede;
GO

ALTER TABLE dbo.Usuario WITH CHECK ADD CONSTRAINT FK_Usuario_UsuarioTipo
    FOREIGN KEY (IdTipoUsuario) REFERENCES dbo.UsuarioTipo(IdTipoUsuario);
ALTER TABLE dbo.Usuario CHECK CONSTRAINT FK_Usuario_UsuarioTipo;
GO

ALTER TABLE dbo.UsuarioVacuna WITH CHECK ADD CONSTRAINT FK_UsuarioVacuna_Usuario
    FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario(IdUsuario)
    ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE dbo.UsuarioVacuna CHECK CONSTRAINT FK_UsuarioVacuna_Usuario;
GO

ALTER TABLE dbo.UsuarioVacuna WITH CHECK ADD CONSTRAINT FK_UsuarioVacuna_Vacuna
    FOREIGN KEY (IdVacuna) REFERENCES dbo.Vacuna(IdVacuna);
ALTER TABLE dbo.UsuarioVacuna CHECK CONSTRAINT FK_UsuarioVacuna_Vacuna;
GO

ALTER TABLE dbo.Vacuna WITH CHECK ADD CONSTRAINT FK_Vacuna_Estado
    FOREIGN KEY (IdEstado) REFERENCES dbo.Estado(IdEstado);
ALTER TABLE dbo.Vacuna CHECK CONSTRAINT FK_Vacuna_Estado;
GO
