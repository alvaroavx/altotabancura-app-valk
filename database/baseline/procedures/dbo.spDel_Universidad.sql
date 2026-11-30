SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvax Vargas
-- Create date: 19/07/2019
-- Description:	Marca como removido una universidad
-- =============================================
CREATE PROCEDURE spDel_Universidad
@IdUniversidad INT
AS
BEGIN
	SET NOCOUNT ON;

    UPDATE Universidad 
	SET IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Removido')
	WHERE IdUniversidad = @IdUniversidad

END

GO
