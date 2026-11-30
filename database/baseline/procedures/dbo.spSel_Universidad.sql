SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[spSel_Universidad]
@IdUniversidad INT = NULL
AS
BEGIN
	SET NOCOUNT ON;
	
	IF @IdUniversidad IS NOT NULL
	BEGIN
		-- Perfil Docente
		SELECT UN.IdUniversidad, UN.Nombre, COUNT(UN.IdUniversidad) AS Cantidad
		FROM Usuario U
		INNER JOIN Sede S ON S.IdSede = U.IdSede
		INNER JOIN Universidad UN ON UN.IdUniversidad = S.IdUniversidad AND UN.IdUniversidad = @IdUniversidad
		WHERE U.IdTipoUsuario = 1 AND U.IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado')
		GROUP BY UN.IdUniversidad, UN.Nombre
		ORDER BY UN.Nombre
	END
	ELSE
	BEGIN
		-- Perfil Administrador

		SELECT UN.IdUniversidad, UN.Nombre, COUNT(U.IdUsuario) AS Cantidad
		FROM Universidad UN
		LEFT JOIN Sede S ON S.IdUniversidad = UN.IdUniversidad
		LEFT JOIN Usuario U ON U.IdSede = S.IdSede
		WHERE UN.IdEstado IN (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado')
		GROUP BY UN.IdUniversidad, UN.Nombre
		ORDER BY UN.Nombre

	END
END


GO
