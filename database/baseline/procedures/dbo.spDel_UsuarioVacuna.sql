SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Alvaro Vargas
-- Create date: 01/08/2019
-- Description:	Desasocia una vacuna a un usuario
-- =============================================
CREATE PROCEDURE [dbo].[spDel_UsuarioVacuna]
@IdUsuarioVacuna INT
AS
BEGIN
	SET NOCOUNT ON;

	DELETE FROM UsuarioVacuna 
	WHERE IdUsuarioVacuna = @IdUsuarioVacuna;
	
END


GO
