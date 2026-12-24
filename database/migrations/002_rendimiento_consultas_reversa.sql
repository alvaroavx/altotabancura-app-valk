/* Reversa de 002_rendimiento_consultas.sql: repone los procedimientos originales
 * (database/baseline/procedures) y quita los índices agregados. No toca filas. */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE [dbo].[spSel_Usuario_Paginado]
@IdUsuario INT,
@Busqueda VARCHAR(500) = '',
@IdUniversidad INT = 0,
@IdSede INT = 0,
@IdCarrera INT = 0,
@FechaVacunaDesde DATE = '',
@FechaVacunaHasta DATE = '',
@NumeroPagina INT = 1,
@TamanoPagina INT = 10,
@OrderBy INT = 1
AS
BEGIN
	SET NOCOUNT ON;
	DECLARE @Buscador TABLE (Componente VARCHAR(100))
	DECLARE @Estados TABLE (IdEstado INT)
	DECLARE @TipoUsuario INT
	SET @TipoUsuario = (SELECT U.IdTipoUsuario FROM Usuario U WHERE U.IdUsuario = @IdUsuario)
	IF @TipoUsuario=1 OR @TipoUsuario=2
		INSERT INTO @Estados
		SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado'
	ELSE
		INSERT INTO @Estados
		SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado'
	
	-- Caja de búsqueda
	INSERT INTO @Buscador(Componente)
	SELECT DISTINCT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(value,'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'),'-',''),'.','')    
	FROM STRING_SPLIT(@Busqueda, ' ')  

	IF @FechaVacunaDesde='' AND @FechaVacunaHasta=''
		-- Seleccion principal si noesta filtrado por fecha
		SELECT
			U.IdUsuario,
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
		ON C.IdCarrera = U.IdCarrera AND U.IdCarrera = (CASE 
				WHEN @IdCarrera = 0 THEN U.IdCarrera
				ELSE @IdCarrera
			END) 

		INNER JOIN Sede S 
		ON S.IdSede = U.IdSede AND U.IdSede = (CASE 
				WHEN @IdSede = 0 THEN U.IdSede
				ELSE @IdSede
			END) 
	
		INNER JOIN Universidad V 
		ON V.IdUniversidad = S.IdUniversidad AND S.IdUniversidad = (CASE 
				WHEN @IdUniversidad = 0 THEN S.IdUniversidad
				ELSE @IdUniversidad
			END) 

		WHERE (B1.IdUsuario IS NOT NULL OR B2.IdUsuario IS NOT NULL)
			AND U.IdTipoUsuario = 1 -- Usuario es alumno
			AND U.IdEstado IN (SELECT IdEstado AS val FROM @Estados) 
	
		ORDER BY 2 DESC,
			CASE WHEN @OrderBy = 1 THEN U.Nombres END ASC,
			CASE WHEN @OrderBy = 2 THEN U.Nombres END DESC,
			CASE WHEN @OrderBy = 3 THEN U.Rut END ASC,
			CASE WHEN @OrderBy = 4 THEN U.Rut END DESC,
			CASE WHEN @OrderBy = 5 THEN U.FechaNacimiento END ASC,
			CASE WHEN @OrderBy = 6 THEN U.FechaNacimiento END DESC,
			CASE WHEN @OrderBy = 7 THEN C.Nombre END ASC,
			CASE WHEN @OrderBy = 8 THEN C.Nombre END DESC,
			CASE WHEN @OrderBy = 9 THEN S.Nombre END ASC,
			CASE WHEN @OrderBy = 10 THEN S.Nombre END DESC,
			CASE WHEN @OrderBy = 11 THEN V.Nombre END ASC,
			CASE WHEN @OrderBy = 12 THEN V.Nombre END DESC
	
		OFFSET (@NumeroPagina - 1) * @TamanoPagina ROWS
		FETCH NEXT (@TamanoPagina - 1) ROWS ONLY;
	
	ELSE
		BEGIN
			IF @FechaVacunaDesde=''
				SET @FechaVacunaDesde='1900-01-01'
			IF @FechaVacunaHasta=''
				SET @FechaVacunaHasta='9999-01-01'

			-- Seleccion principal filtrado por fecha
			SELECT
				U.IdUsuario,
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
			ON C.IdCarrera = U.IdCarrera AND U.IdCarrera = (CASE 
					WHEN @IdCarrera = 0 THEN U.IdCarrera
					ELSE @IdCarrera
				END) 

			INNER JOIN Sede S 
			ON S.IdSede = U.IdSede AND U.IdSede = (CASE 
					WHEN @IdSede = 0 THEN U.IdSede
					ELSE @IdSede
				END) 
	
			INNER JOIN Universidad V 
			ON V.IdUniversidad = S.IdUniversidad AND S.IdUniversidad = (CASE 
					WHEN @IdUniversidad = 0 THEN S.IdUniversidad
					ELSE @IdUniversidad
				END) 

			WHERE (B1.IdUsuario IS NOT NULL OR B2.IdUsuario IS NOT NULL)
				AND U.IdTipoUsuario = 1 -- Usuario es alumno
				AND U.IdEstado IN (SELECT IdEstado AS val FROM @Estados) 
				AND U.IdUsuario IN (SELECT IdUsuario
									FROM UsuarioVacuna
									WHERE Fecha BETWEEN @FechaVacunaDesde AND @FechaVacunaHasta
									GROUP BY IdUsuario)
	
			ORDER BY 2 DESC,
				CASE WHEN @OrderBy = 1 THEN U.Nombres END ASC,
				CASE WHEN @OrderBy = 2 THEN U.Nombres END DESC,
				CASE WHEN @OrderBy = 3 THEN U.Rut END ASC,
				CASE WHEN @OrderBy = 4 THEN U.Rut END DESC,
				CASE WHEN @OrderBy = 5 THEN U.FechaNacimiento END ASC,
				CASE WHEN @OrderBy = 6 THEN U.FechaNacimiento END DESC,
				CASE WHEN @OrderBy = 7 THEN C.Nombre END ASC,
				CASE WHEN @OrderBy = 8 THEN C.Nombre END DESC,
				CASE WHEN @OrderBy = 9 THEN S.Nombre END ASC,
				CASE WHEN @OrderBy = 10 THEN S.Nombre END DESC,
				CASE WHEN @OrderBy = 11 THEN V.Nombre END ASC,
				CASE WHEN @OrderBy = 12 THEN V.Nombre END DESC
	
			OFFSET (@NumeroPagina - 1) * @TamanoPagina ROWS
			FETCH NEXT (@TamanoPagina - 1) ROWS ONLY;
		END
END

/*
DECLARE @FechaVacunaDesde DATE
SET @FechaVacunaDesde = '01/01/1990'
DECLARE @FechaVacunaHasta DATE
SET @FechaVacunaHasta = '01/01/9999'

SELECT IdUsuario
FROM UsuarioVacuna
WHERE Fecha BETWEEN @FechaVacunaDesde AND @FechaVacunaHasta
GROUP BY IdUsuario
*/

--select * from Usuario order by IdUsuario asc
select count(*) from Usuario
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE [dbo].[spSel_Usuario_Total]
@IdUsuario INT,
@Busqueda VARCHAR(500) = '',
@IdUniversidad INT = 0,
@IdSede INT = 0,
@IdCarrera INT = 0,
@FechaVacunaDesde DATE = '',
@FechaVacunaHasta DATE = ''
AS
BEGIN
	SET NOCOUNT ON;
	DECLARE @Buscador TABLE (Componente VARCHAR(100))
	DECLARE @Estados TABLE (IdEstado INT)
	DECLARE @TipoUsuario INT
	SET @TipoUsuario = (SELECT U.IdTipoUsuario FROM Usuario U WHERE U.IdUsuario = @IdUsuario)
	IF @TipoUsuario=1 OR @TipoUsuario=2
		INSERT INTO @Estados
		SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado'
	ELSE
		INSERT INTO @Estados
		SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado'
	
	-- Caja de búsqueda
	INSERT INTO @Buscador(Componente)
	SELECT DISTINCT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(value,'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'),'-',''),'.','')    
	FROM STRING_SPLIT(@Busqueda, ' ')  

	IF @FechaVacunaDesde='' AND @FechaVacunaHasta=''
		-- Seleccion principal si noesta filtrado por fecha
		SELECT
			COUNT(U.IdUsuario)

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
		ON C.IdCarrera = U.IdCarrera AND U.IdCarrera = (CASE 
				WHEN @IdCarrera = 0 THEN U.IdCarrera
				ELSE @IdCarrera
			END) 

		INNER JOIN Sede S 
		ON S.IdSede = U.IdSede AND U.IdSede = (CASE 
				WHEN @IdSede = 0 THEN U.IdSede
				ELSE @IdSede
			END) 
	
		INNER JOIN Universidad V 
		ON V.IdUniversidad = S.IdUniversidad AND S.IdUniversidad = (CASE 
				WHEN @IdUniversidad = 0 THEN S.IdUniversidad
				ELSE @IdUniversidad
			END) 

		WHERE (B1.IdUsuario IS NOT NULL OR B2.IdUsuario IS NOT NULL)
			AND U.IdTipoUsuario = 1 -- Usuario es alumno
			AND U.IdEstado IN (SELECT IdEstado AS val FROM @Estados) 
	
	ELSE
		BEGIN
			IF @FechaVacunaDesde=''
				SET @FechaVacunaDesde='1900-01-01'
			IF @FechaVacunaHasta=''
				SET @FechaVacunaHasta='9999-01-01'

			-- Seleccion principal filtrado por fecha
			SELECT
				COUNT(U.IdUsuario)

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
			ON C.IdCarrera = U.IdCarrera AND U.IdCarrera = (CASE 
					WHEN @IdCarrera = 0 THEN U.IdCarrera
					ELSE @IdCarrera
				END) 

			INNER JOIN Sede S 
			ON S.IdSede = U.IdSede AND U.IdSede = (CASE 
					WHEN @IdSede = 0 THEN U.IdSede
					ELSE @IdSede
				END) 
	
			INNER JOIN Universidad V 
			ON V.IdUniversidad = S.IdUniversidad AND S.IdUniversidad = (CASE 
					WHEN @IdUniversidad = 0 THEN S.IdUniversidad
					ELSE @IdUniversidad
				END) 

			WHERE (B1.IdUsuario IS NOT NULL OR B2.IdUsuario IS NOT NULL)
				AND U.IdTipoUsuario = 1 -- Usuario es alumno
				AND U.IdEstado IN (SELECT IdEstado AS val FROM @Estados) 
				AND U.IdUsuario IN (SELECT IdUsuario
									FROM UsuarioVacuna
									WHERE Fecha BETWEEN @FechaVacunaDesde AND @FechaVacunaHasta
									GROUP BY IdUsuario)
	
		END
END

GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Vargas, Alvaro
-- Create date: 12/04/2019
-- Description:	Extrae un listado de usuarios
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[spSel_Usuario]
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

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		Alvaro Vargas Quezada
-- Create date: 15.04.2019
-- Description:	Obtiene al usuario por su rut
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[spSel_Usuario_Rut]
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

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- =============================================
-- Author:		AlvaxVargas
-- Create date: 06-05-2019
-- Description:	Autentifica y reconoce al usuario
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[spRec_Usuario_Autentificar]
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

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE [dbo].[spSel_Sede]
@IdUniversidad INT = NULL
AS
BEGIN
	SET NOCOUNT ON;
	IF @IdUniversidad IS NOT NULL
	BEGIN
		-- Perfil Docente
		SELECT S.IdSede, S.Nombre, COUNT(U.IdSede) AS Cantidad
		FROM Usuario U
		INNER JOIN Sede S ON S.IdSede = U.IdSede AND S.IdUniversidad = @IdUniversidad
		WHERE U.IdTipoUsuario = 1 AND U.IdEstado = (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado')
		GROUP BY S.IdSede, S.Nombre
		ORDER BY S.Nombre
	END
	ELSE 
	BEGIN
		-- Perfil Administrador
		SELECT S.IdSede, S.Nombre, V.Nombre AS Universidad, COUNT(U.IdSede) AS Cantidad
		FROM Sede S
		LEFT JOIN Universidad V ON V.IdUniversidad = S.IdUniversidad
		LEFT JOIN Usuario U ON U.IdSede = S.IdSede 
			AND U.IdTipoUsuario = 1 
			AND U.IdEstado IN (SELECT IdEstado FROM Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado')
		WHERE S.IdEstado NOT IN (SELECT IdEstado FROM Estado WHERE Nombre = 'Removido')
		GROUP BY S.IdSede, S.Nombre, V.Nombre
		ORDER BY S.Nombre
	END
END
GO

DROP FUNCTION IF EXISTS dbo.Fn_PatronBusqueda;
DROP INDEX IF EXISTS IX_Usuario_Rut ON dbo.Usuario;
DROP INDEX IF EXISTS IX_Usuario_Filtros ON dbo.Usuario;
DROP INDEX IF EXISTS IX_Usuario_Listado ON dbo.Usuario;
DROP INDEX IF EXISTS IX_UsuarioVacuna_IdUsuarioVacuna ON dbo.UsuarioVacuna;
DROP INDEX IF EXISTS IX_UsuarioVacuna_IdVacuna ON dbo.UsuarioVacuna;
DROP INDEX IF EXISTS IX_UsuarioVacuna_Fecha ON dbo.UsuarioVacuna;
IF EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Rendimiento.Version')
 EXEC sys.sp_dropextendedproperty @name=N'AVX.Rendimiento.Version';
SELECT 'Rendimiento 002 revertido' Resultado;
GO
