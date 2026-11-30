SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[spSel_Carrera]
@IdUniversidad INT = NULL
AS
BEGIN
	SET NOCOUNT ON;

	IF @IdUniversidad IS NOT NULL
	BEGIN
		-- Perfil Docente
		SELECT C.IdCarrera, C.Nombre, COUNT(C.IdCarrera) AS Cantidad
		FROM Usuario U
		INNER JOIN Carrera C ON C.IdCarrera = U.IdCarrera
		INNER JOIN Sede S ON S.IdSede = U.IdSede AND S.IdUniversidad = @IdUniversidad
		WHERE U.IdTipoUsuario = 1 AND U.IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado')
		GROUP BY C.IdCarrera, C.Nombre
		ORDER BY C.Nombre
	END
	ELSE 
	BEGIN
		-- Perfil Administrador
		SELECT C.IdCarrera, C.Nombre, COUNT(U.IdCarrera) AS Cantidad
		FROM Carrera C
		LEFT JOIN Usuario U ON U.IdCarrera = C.IdCarrera AND U.IdTipoUsuario = 1 AND U.IdEstado IN (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado')
		WHERE C.IdEstado IN (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado')
		GROUP BY C.IdCarrera, C.Nombre
		ORDER BY C.Nombre

	END
END




GO
