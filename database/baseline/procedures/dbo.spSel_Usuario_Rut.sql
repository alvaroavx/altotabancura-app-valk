SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvaro Vargas Quezada
-- Create date: 15.04.2019
-- Description:	Obtiene al usuario por su rut
-- =============================================
CREATE  PROCEDURE [dbo].[spSel_Usuario_Rut]
@Rut VARCHAR(15)
AS
BEGIN
	SET NOCOUNT ON;
    
	SELECT U.IdUsuario,
		U.Nombres, 
		U.Apellidos, 
		U.Rut, 
		U.Username,
		CASE 
			WHEN LEFT(U.FechaNacimiento,4) = '1900' THEN ''
			ELSE U.FechaNacimiento
		END FechaNacimiento,
		C.Nombre AS Carrera,
		S.Nombre AS Sede,
		S.IdSede AS IdSede,
		W.NombreLargo AS Universidad,
		W.IdUniversidad AS IdUniversidad
		
	FROM Usuario U

	INNER JOIN Carrera C
	ON C.IdCarrera = U.IdCarrera

	INNER JOIN Sede S 
	ON S.IdSede = U.IdSede 
	
	INNER JOIN Universidad W 
	ON W.IdUniversidad = S.IdUniversidad

	WHERE U.Rut = dbo.Fn_FormatearRut(@Rut)

	GROUP BY U.IdUsuario, U.Nombres, U.Apellidos, U.Rut, U.Username, U.FechaNacimiento, C.Nombre, S.Nombre, S.IdSede, W.NombreLargo, W.IdUniversidad

END

GO
