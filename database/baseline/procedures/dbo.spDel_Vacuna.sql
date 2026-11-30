SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Alvax Vargas
-- Create date: 19/07/2019
-- Description:	Marca como removido una vacuna
-- =============================================
CREATE PROCEDURE spDel_Vacuna
@IdVacuna INT
AS
BEGIN
	SET NOCOUNT ON;

    UPDATE Vacuna
	SET IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Removido')
	WHERE IdVacuna = @IdVacuna

END

GO
