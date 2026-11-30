SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvax Vargas
-- Create date: 14/06/2019
-- Description:	Obtiene las Carreras por la Sede
-- =============================================
CREATE PROCEDURE [dbo].[spSel_CarreraBySede]
@IdSede INT,
@IdUsuario INT
AS
BEGIN
	SET NOCOUNT ON;
	
	DECLARE @TipoUsuario INT
	SET @TipoUsuario = (SELECT U.IdTipoUsuario FROM Usuario U WHERE U.IdUsuario = @IdUsuario)

	SELECT C.IdCarrera, C.Nombre, COUNT(C.IdCarrera) AS Cantidad
	FROM Usuario U
	INNER JOIN Carrera C ON C.IdCarrera = U.IdCarrera
	INNER JOIN Sede S ON S.IdSede = U.IdSede AND U.IdSede = @IdSede
	INNER JOIN Universidad UN ON UN.IdUniversidad = S.IdUniversidad
	WHERE U.IdTipoUsuario = 1 
		AND U.IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado')
		AND UN.IdUniversidad IN (
		CASE
			WHEN @TipoUsuario = 2
				THEN (SELECT U.IdUniversidad FROM Universidad	U
						INNER JOIN Sede S ON S.IdUniversidad = U.IdUniversidad
						INNER JOIN Usuario US ON US.IdSede = S.IdSede
						WHERE US.IdUsuario = @IdUsuario)
			ELSE 
				(SELECT U.IdUniversidad FROM Universidad U)
		END	)
	GROUP BY C.IdCarrera, C.Nombre
	ORDER BY C.Nombre
END

GO
