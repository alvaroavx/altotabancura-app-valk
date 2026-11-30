SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvaro Vargas
-- Create date: 01/08/2019
-- Description:	Obtiene la ultima vacuna ingresada al usuario
-- =============================================
CREATE PROCEDURE [dbo].[spSel_VacunaUltima]
@IdUsuario INT
AS
BEGIN
	SET NOCOUNT ON;

	SELECT TOP 1
		UV.IdUsuarioVacuna,
		UV.Numero,
		UV.IdVacuna,
		UV.Fecha
	FROM UsuarioVacuna UV
	WHERE UV.IdUsuario = @IdUsuario
	ORDER BY UV.IdUsuarioVacuna DESC
		
END


GO
