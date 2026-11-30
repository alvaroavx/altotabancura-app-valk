SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Alvaro Vargas
-- Create date: 01/08/2019
-- Description:	Asocia una vacuna a un usuario
-- =============================================
CREATE PROCEDURE [dbo].[spIns_UsuarioVacuna]
@IdUsuarioVacuna INT,
@IdVacuna INT,
@IdUsuario INT,
@Numero INT,
@Fecha DATE
AS
BEGIN
	SET NOCOUNT ON;

	-- SI ES CERO ENTONCES ES UNA CREACION
	IF @IdUsuarioVacuna = 0
	BEGIN
		DECLARE @NumeroSiguiente INT
		SET @NumeroSiguiente = (SELECT MAX(Numero) FROM UsuarioVacuna WHERE IdUsuario = @IdUsuario)+1;

		IF NOT EXISTS(SELECT TOP 1 IdVacuna FROM Vacuna WHERE Vacuna = 'SIN INFORMACIÓN')
		BEGIN
			INSERT INTO [dbo].[Vacuna]([Vacuna],[Folio],[IdEstado])
			VALUES('SIN INFORMACIÓN', 'Sin Lote', 1)
		END
		DECLARE @Vacuna INT
		SET @Vacuna = (SELECT TOP 1 IdVacuna FROM Vacuna WHERE Vacuna = 'SIN INFORMACIÓN')

		INSERT INTO [dbo].[UsuarioVacuna]([IdVacuna],[IdUsuario],[Fecha],[Numero],[Observacion])
		VALUES (@Vacuna, @IdUsuario, CONVERT(VARCHAR(10), GETDATE(), 111), @NumeroSiguiente, '');
	END
	ELSE
	BEGIN
		UPDATE [dbo].[UsuarioVacuna]
		SET IdVacuna = @IdVacuna, IdUsuario = @IdUsuario, Numero = @Numero, Fecha = @Fecha
		WHERE IdUsuarioVacuna = @IdUsuarioVacuna
	END
END


GO
