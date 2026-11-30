SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Alvaro Vargas
-- Create date: 19/07/2019
-- Description:	Crea o modifica una carrera
-- =============================================
CREATE PROCEDURE [dbo].[spIns_Carrera]
@IdCarrera INT,
@Nombre VARCHAR(50)
AS
BEGIN
	SET NOCOUNT ON;

	-- SI ES CERO ENTONCES SE CREA
	IF @IdCarrera = 0
	BEGIN
		INSERT INTO [dbo].[Carrera]([Nombre])
		VALUES (@Nombre);
	END
	ELSE
	BEGIN
		UPDATE [dbo].[Carrera]
		SET Nombre = @Nombre
		WHERE IdCarrera = @IdCarrera
	END

END


GO
