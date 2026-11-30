SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvaro Vargas
-- Create date: 08/07/2019
-- Description:	Crea o modifica una universidad
-- =============================================
CREATE PROCEDURE [dbo].[spIns_Universidad]
@IdUniversidad INT,
@Nombre VARCHAR(50)
AS
BEGIN
	SET NOCOUNT ON;

	-- SI ES CERO ENTONCES SE CREA
	IF @IdUniversidad = 0
	BEGIN
		INSERT INTO [dbo].[Universidad] ([Nombre], [NombreLargo]) 
		VALUES (@Nombre, @Nombre);
	END
	ELSE
	BEGIN
		IF @Nombre <> ''
		BEGIN 
			UPDATE [dbo].[Universidad]
			SET Nombre = @Nombre, NombreLargo = @Nombre
			WHERE IdUniversidad = @IdUniversidad
		END
	END

END

GO
