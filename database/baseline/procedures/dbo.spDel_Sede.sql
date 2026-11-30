SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Alvax Vargas
-- Create date: 19/07/2019
-- Description:	Marca como removido una sede
-- =============================================
CREATE PROCEDURE spDel_Sede
@IdSede INT
AS
BEGIN
	SET NOCOUNT ON;

    UPDATE Sede
	SET IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Removido')
	WHERE IdSede = @IdSede

END

GO
