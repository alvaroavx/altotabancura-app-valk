SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
create PROCEDURE [dbo].[spSel_SedeByUniversidad]
@IdSede INT = NULL
AS
BEGIN
	SET NOCOUNT ON;

	IF @IdSede IS NOT NULL
	BEGIN
		SELECT 
			SedesPorUniversidad.IdSede, 
			U.Nombre,
			U.IdUniversidad
		FROM Universidad U JOIN (
			SELECT * FROM Sede S
			WHERE IdSede IN (
				SELECT MAX(IdSede) FROM Sede GROUP BY IdUniversidad
			)
		) AS SedesPorUniversidad ON U.IdUniversidad = SedesPorUniversidad.IdUniversidad
		ORDER BY 2 ASC
	END
	ELSE 
	BEGIN
		SELECT 
			SedesPorUniversidad.IdSede, 
			U.Nombre,
			U.IdUniversidad
		FROM Universidad U JOIN (
			SELECT * FROM Sede S
			WHERE IdSede IN (
				SELECT MAX(IdSede) FROM Sede GROUP BY IdUniversidad
			)
		) AS SedesPorUniversidad ON U.IdUniversidad = SedesPorUniversidad.IdUniversidad
		ORDER BY 2 ASC
	END
END




GO
