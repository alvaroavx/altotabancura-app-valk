SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[spSel_Vacuna]
AS
BEGIN
	SET NOCOUNT ON;

	SELECT V.IdVacuna, V.Vacuna, V.Folio, COUNT(UV.IdVacuna) AS Cantidad
	FROM Vacuna V
	LEFT JOIN UsuarioVacuna UV ON V.IdVacuna = UV.IdVacuna
	WHERE V.IdEstado NOT IN (SELECT IdEstado FROM Estado WHERE Nombre = 'Removido')
	GROUP BY V.IdVacuna, V.Vacuna, V.Folio
	ORDER BY 2 ASC
		
END


GO
