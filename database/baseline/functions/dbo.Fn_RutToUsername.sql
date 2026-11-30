SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

  CREATE FUNCTION [dbo].[Fn_RutToUsername] 
(	
	@Rut VARCHAR(12)
)
RETURNS VARCHAR(12)
AS
BEGIN
	
	DECLARE @nuevo_rut VARCHAR(12);

	SET @Rut = REPLACE(@Rut,'.', '');
	SET @Rut = REPLACE(@Rut, '-', '');

	SET @nuevo_rut = LEFT(@Rut, LEN(@Rut)-1)

	RETURN (@nuevo_rut)
END
GO
