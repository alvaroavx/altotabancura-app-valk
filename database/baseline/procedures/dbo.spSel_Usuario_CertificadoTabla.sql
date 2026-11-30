SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvaro Vargas Quezada
-- Create date: 19.07.2020
-- Description:	Obtiene informacion para el certificado tipo tabla
-- =============================================
create PROCEDURE [dbo].[spSel_Usuario_CertificadoTabla]
@IdUsuario INT
AS
BEGIN
	SET NOCOUNT ON;
    
	SELECT TOP 5 
		U.Nombres + ' ' + U.Apellidos AS Nombre,
		U.Rut,
		UV.Fecha,
		V.Vacuna,
		V.Folio,
		UV.Numero

	FROM Usuario U
	
	LEFT JOIN UsuarioVacuna UV ON UV.IdUsuario = U.IdUsuario

	LEFT JOIN Vacuna V ON UV.IdVacuna = V.IdVacuna
	
	WHERE U.IdUsuario = @IdUsuario
	
	ORDER BY 3 DESC, 4

END

GO
