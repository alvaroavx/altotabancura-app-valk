SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[spSel_Sede]
@IdUniversidad INT = NULL
AS
BEGIN
	SET NOCOUNT ON;
	IF @IdUniversidad IS NOT NULL
	BEGIN
		-- Perfil Docente
		SELECT S.IdSede, S.Nombre, COUNT(U.IdSede) AS Cantidad
		FROM Usuario U
		INNER JOIN Sede S ON S.IdSede = U.IdSede AND S.IdUniversidad = @IdUniversidad
		WHERE U.IdTipoUsuario = 1 AND U.IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado')
		GROUP BY S.IdSede, S.Nombre
		ORDER BY S.Nombre
	END
	ELSE 
	BEGIN
		-- Perfil Administrador
		SELECT S.IdSede, S.Nombre, V.Nombre AS Universidad, COUNT(U.IdSede) AS Cantidad
		FROM Sede S
		LEFT JOIN Universidad V ON V.IdUniversidad = S.IdUniversidad
		LEFT JOIN Usuario U ON U.IdSede = S.IdSede 
			AND U.IdTipoUsuario = 1 
			AND U.IdEstado IN (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado')
		WHERE S.IdEstado NOT IN (SELECT IdEstado FROM Estado WHERE Nombre = 'Removido')
		GROUP BY S.IdSede, S.Nombre, V.Nombre
		ORDER BY S.Nombre
	END
END
GO
