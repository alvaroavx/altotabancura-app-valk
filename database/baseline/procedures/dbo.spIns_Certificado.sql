SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Alvaro Vargas
-- Create date: 01/08/2019
-- Description:	Guarda certificado generado
-- =============================================
CREATE PROCEDURE [dbo].[spIns_Certificado]
@IdUsuario INT,
@Codigo VARCHAR(50),
@Url VARCHAR(200)
AS
BEGIN
	SET NOCOUNT ON;

	INSERT INTO [dbo].[Certificado]([IdUsuario],[Hash],[FechaGenerado],[URL])
	VALUES (@IdUsuario, @Codigo, CONVERT(VARCHAR(10), GETDATE(), 111), @Url);

END

GO
