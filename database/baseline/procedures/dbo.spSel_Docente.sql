SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
create PROCEDURE [dbo].[spSel_Docente]
AS
BEGIN
	SET NOCOUNT ON;
	SELECT IdUsuario, Nombres, Apellidos, U.Username, u.IdSede, Uv.Nombre
	FROM Usuario U
	INNER JOIN Sede S ON U.IdSede = S.IdSede
	INNER JOIN Universidad Uv ON S.IdUniversidad = Uv.IdUniversidad
	WHERE IdTipoUsuario = 2 -- Docente
		AND U.IdEstado IN (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado')
END
GO
