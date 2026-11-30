SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Vargas, Alvaro
-- Create date: 12/04/2019
-- Description:	Extrae un listado de usuarios
-- =============================================
CREATE PROCEDURE [dbo].[spSel_Usuario]
@Busqueda VARCHAR(500) = '',
@Filtros XML = '',
@IdUsuario INT
AS
BEGIN
	SET NOCOUNT ON;
	DECLARE @Buscador TABLE (Componente VARCHAR(100))
	DECLARE @DatosFiltros TABLE (IdTipoFiltro INT, Valor VARCHAR(MAX))
	
	DECLARE @Estados TABLE (IdEstado INT)
	DECLARE @TipoUsuario INT
	SET @TipoUsuario = (SELECT U.IdTipoUsuario FROM Usuario U WHERE U.IdUsuario = @IdUsuario)

	IF @TipoUsuario=1 OR @TipoUsuario=2
		INSERT INTO @Estados
		SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado'
	ELSE
		INSERT INTO @Estados
		SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado'

	INSERT INTO @DatosFiltros(IdTipoFiltro, Valor)
	SELECT 
	x.v.value('idtipo[1]','INT') IdTipoFiltro,
	x.v.value('valor[1]','VARCHAR(MAX)') Valor
	FROM @Filtros.nodes('/data/row') x(v)
	/*	TipoFiltro
		1=Universidad
		2=Sede
		3=Carrera
	*/
	IF NOT EXISTS(SELECT '' FROM @DatosFiltros D WHERE D.IdTipoFiltro = 1)
	BEGIN
		INSERT INTO @DatosFiltros VALUES (1,0)
	END
	IF NOT EXISTS(SELECT '' FROM @DatosFiltros D WHERE D.IdTipoFiltro = 2)
	BEGIN
		INSERT INTO @DatosFiltros VALUES (2,0)
	END
	IF NOT EXISTS(SELECT '' FROM @DatosFiltros D WHERE D.IdTipoFiltro = 3)
	BEGIN
		INSERT INTO @DatosFiltros VALUES (3,0)
	END
	INSERT INTO @Buscador(Componente)
	SELECT DISTINCT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(value,'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'),'-',''),'.','')    
	FROM STRING_SPLIT(@Busqueda, ' ')  


	SELECT TOP 5000 U.IdUsuario,
		ISNULL(B1.Peso,0) + ISNULL(B2.Peso,0) Peso,
		U.Nombres, 
		U.Apellidos, 
		U.Rut,
		CASE 
			WHEN LEFT(U.FechaNacimiento,4) = '1900' THEN ''
			ELSE U.FechaNacimiento
		END FechaNacimiento,
		U.IdCarrera,
		C.Nombre Carrera, 
		U.IdSede,  
		S.Nombre Sede, 
		V.Nombre AS Universidad,
		(SELECT COUNT(IdUsuario) FROM UsuarioVacuna WHERE IdUsuario = U.IdUsuario) AS Vacunas

	FROM Usuario U

	LEFT JOIN (
		SELECT 3 Peso, U1.IdUsuario
		FROM Usuario U1
		INNER JOIN @Buscador B
		ON REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(U1.Nombres,'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u') LIKE '%' + B.Componente + '%' 
		OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(U1.Apellidos,'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u') LIKE '%' + B.Componente + '%' 
	) B1
	ON U.IdUsuario = B1.IdUsuario

	LEFT JOIN (
		SELECT 5 Peso, U1.IdUsuario
		FROM Usuario U1
		INNER JOIN @Buscador B
		ON REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(U1.Rut,'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'),'-',''),'.','') LIKE '%' + B.Componente + '%'
	) B2
	ON U.IdUsuario = B2.IdUsuario

	INNER JOIN Carrera C
	ON U.IdCarrera = C.IdCarrera

	INNER JOIN Sede S 
	ON S.IdSede = U.IdSede 
	
	INNER JOIN Universidad V 
	ON V.IdUniversidad = S.IdUniversidad
	
	INNER JOIN (SELECT U1.IdUsuario
		FROM Usuario U1
		INNER JOIN Sede S1
		ON U1.IdSede = S1.IdSede

		INNER JOIN @DatosFiltros D
		ON D.Valor IN (0, S1.IdUniversidad)
		AND D.IdTipoFiltro = 1
	) F1
	ON U.IdUsuario = F1.IdUsuario
	
	INNER JOIN (SELECT U1.IdUsuario
		FROM Usuario U1
		INNER JOIN @DatosFiltros D
		ON D.Valor IN (0, U1.IdSede)
		AND D.IdTipoFiltro = 2
	) F2
	ON U.IdUsuario = F2.IdUsuario

	INNER JOIN (SELECT U1.IdUsuario
		FROM Usuario U1
		INNER JOIN @DatosFiltros D
		ON D.Valor IN (0, U1.IdCarrera)
		AND D.IdTipoFiltro = 3
	) F3
	ON U.IdUsuario = F3.IdUsuario

	WHERE (B1.IdUsuario IS NOT NULL OR B2.IdUsuario IS NOT NULL)
		AND U.IdTipoUsuario = 1 
		AND U.IdEstado IN (SELECT IdEstado AS val FROM @Estados)
		
	ORDER BY 2 DESC,4,3
END

GO
