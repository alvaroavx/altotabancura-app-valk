SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvaro Vargas Quezada
-- Create date: 15.04.2019
-- Description:	Obtiene informacion de un usuario y sus vacunas
-- =============================================
CREATE PROCEDURE [dbo].[spSel_Usuario_Vacunas]
@IdUsuario INT
AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT 
		UV.IdUsuarioVacuna,
		V.IdVacuna,
		V.Vacuna, 
		V.Folio AS Lote, 
		UV.Numero AS Dosis, 
		UV.Fecha,
		UV.Observacion

	FROM Vacuna V

	INNER JOIN UsuarioVacuna UV
	ON UV.IdVacuna = V.IdVacuna AND UV.IdUsuario = @IdUsuario

	ORDER BY UV.Fecha ASC

END

GO
