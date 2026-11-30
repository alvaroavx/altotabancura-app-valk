SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvax VArgas
-- Create date: 14-06-2019
-- Description:	Obtiene las Sedes de una Carrera dada
-- =============================================
CREATE PROCEDURE [dbo].[spSel_SedeByCarrera]
@IdCarrera INT,
@IdUsuario INT
AS
BEGIN
	SET NOCOUNT ON;

	DECLARE @TipoUsuario INT
	SET @TipoUsuario = (SELECT U.IdTipoUsuario FROM Usuario U WHERE U.IdUsuario = @IdUsuario)

	SELECT S.IdSede, S.Nombre, COUNT(U.IdSede) AS Cantidad
	FROM Usuario U
	INNER JOIN Sede S ON S.IdSede = U.IdSede 
	INNER JOIN Universidad UN ON UN.IdUniversidad = S.IdUniversidad
	WHERE U.IdTipoUsuario = 1 
		AND U.IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado')
		AND U.IdCarrera = @IdCarrera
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
	GROUP BY S.IdSede, S.Nombre
	ORDER BY S.Nombre

END


GO
