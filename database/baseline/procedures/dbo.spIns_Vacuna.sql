SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Alvaro Vargas
-- Create date: 19/07/2019
-- Description:	Crea o modifica una vacuna
-- =============================================
CREATE PROCEDURE [dbo].[spIns_Vacuna]
@IdVacuna INT,
@Vacuna VARCHAR(50),
@Lote VARCHAR(50)
AS
BEGIN
	SET NOCOUNT ON;

	-- SI ES CERO ENTONCES SE CREA
	IF @IdVacuna = 0
	BEGIN
		INSERT INTO [dbo].[Vacuna]([Vacuna],[Folio])
		VALUES (@Vacuna, @Lote);
	END
	ELSE
	BEGIN
		UPDATE [dbo].[Vacuna]
		SET Vacuna = @Vacuna, Folio = @Lote
		WHERE IdVacuna = @IdVacuna
	END
END


GO
