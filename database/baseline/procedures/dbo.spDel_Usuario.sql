SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Alvax Vargas
-- Create date: 19/07/2019
-- Description:	Marca como removido un Usuario
-- =============================================
create PROCEDURE [dbo].[spDel_Usuario]
@IdUsuario INT
AS
BEGIN
	SET NOCOUNT ON;

    UPDATE Usuario
	SET IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Removido')
	WHERE IdUsuario = @IdUsuario

END

GO
