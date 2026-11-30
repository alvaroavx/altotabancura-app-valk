SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		AlvaxVargas
-- Create date: 06-05-2019
-- Description:	Autentifica y reconoce al usuario
-- =============================================
CREATE PROCEDURE [dbo].[spRec_Usuario_Autentificar]
@Usuario VARCHAR(50),
@Clave VARCHAR(200)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT U.IdUsuario, U.Username, U.IdTipoUsuario, V.IdUniversidad

	FROM Usuario U

	LEFT JOIN Sede S
	ON S.IdSede = U.IdSede

	LEFT JOIN Universidad V 
	ON V.IdUniversidad = S.IdUniversidad

	WHERE LOWER(U.Username) = LOWER(@Usuario)
			AND Password = HASHBYTES('SHA1', @Clave)
			AND U.IdEstado = 1

END

GO
