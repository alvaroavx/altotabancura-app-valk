SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[spSel_UniversidadSedes]
AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT 
		U.IdUniversidad, 
		U.Nombre AS NombreUniversidad, 
		S.IdSede,
		S.Nombre AS NombreSede
	FROM Universidad U
	INNER JOIN Sede	S ON S.IdUniversidad = U.IdUniversidad
	ORDER BY U.Nombre

END


GO
