SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvaro Vargas
-- Create date: 19/07/2019
-- Description:	Crea o modifica una sede
-- =============================================
CREATE PROCEDURE [dbo].[spIns_Sede]
@IdSede INT,
@IdUniversidad INT,
@Nombre VARCHAR(100)
AS
BEGIN
	SET NOCOUNT ON;

	-- SI ES CERO ENTONCES SE CREA
	IF @IdSede = 0
	BEGIN
		INSERT INTO [dbo].[Sede] ([IdUniversidad], [Nombre])
		VALUES(@IdUniversidad, @Nombre);
	END
	ELSE
	BEGIN
		UPDATE [dbo].[Sede]
		SET Nombre = @Nombre, IdUniversidad = @IdUniversidad
		WHERE IdSede = @IdSede
	END

END

GO
