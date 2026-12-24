/* Corrección de la búsqueda de alumnos - 003
 * Requiere 002_rendimiento_consultas.sql y ejecución como db_owner. Se puede reejecutar.
 * No modifica datos. Cambia lo que devuelve la búsqueda:
 *  1. Cada página trae @TamanoPagina filas; antes traía una menos y ese alumno no aparecía.
 *  2. Con varias palabras el alumno debe coincidir con todas, cada una en nombre, apellido o RUT.
 *  3. Cada alumno aparece una sola vez y el total cuenta alumnos.
 * Reversa: volver a ejecutar 002_rendimiento_consultas.sql.
 */
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Rendimiento.Version')
 OR OBJECT_ID(N'dbo.Fn_PatronBusqueda',N'FN') IS NULL
 THROW 51210,'Primero ejecute 002_rendimiento_consultas.sql.',1;
GO

CREATE OR ALTER PROCEDURE dbo.spSel_Usuario_Paginado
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

	-- El administrador ve publicados y eliminados; alumno y docente, solo publicados.
	DECLARE @VeEliminados BIT = 1, @FiltraFecha BIT = 1, @SinTexto BIT = 0;
	IF EXISTS (SELECT 1 FROM dbo.Usuario WHERE IdUsuario = @IdUsuario AND IdTipoUsuario IN (1,2))
		SET @VeEliminados = 0;

	IF @FechaVacunaDesde = '' AND @FechaVacunaHasta = ''
		SET @FiltraFecha = 0;
	IF @FechaVacunaDesde = '' SET @FechaVacunaDesde = '1900-01-01';
	IF @FechaVacunaHasta = '' SET @FechaVacunaHasta = '9999-01-01';

	DECLARE @Buscador TABLE (Id INT IDENTITY(1,1) PRIMARY KEY, Patron VARCHAR(8000), SoloLetras BIT);
	INSERT INTO @Buscador (Patron, SoloLetras)
	SELECT dbo.Fn_PatronBusqueda(P.Palabra), CASE WHEN P.Palabra COLLATE Modern_Spanish_BIN2 LIKE '%[a-jl-zA-JL-Z]%' THEN 1 ELSE 0 END
	FROM (SELECT DISTINCT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(value,'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'),'-',''),'.','') Palabra
		FROM STRING_SPLIT(@Busqueda, ' ')) P
	ORDER BY DATALENGTH(P.Palabra) DESC;
	-- Los espacios de más no son palabras.
	DELETE FROM @Buscador WHERE Patron = '%%' AND Id > 1;

	-- Sin palabras todos coinciden con el mismo peso: no hace falta comparar texto.
	IF NOT EXISTS (SELECT 1 FROM @Buscador WHERE Patron <> '%%')
		AND EXISTS (SELECT 1 FROM @Buscador)
		AND NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE Rut IS NULL)
		SET @SinTexto = 1;

	-- Página pedida: solo claves. Los datos se completan al final para esas filas.
	DECLARE @Pagina TABLE (Orden INT IDENTITY(1,1) PRIMARY KEY, IdUsuario INT NOT NULL, Peso INT NOT NULL);

	IF @SinTexto = 1
		INSERT INTO @Pagina (IdUsuario, Peso)
		SELECT U.IdUsuario, 8
		FROM dbo.Usuario U
		INNER JOIN dbo.Carrera C ON C.IdCarrera = U.IdCarrera
		INNER JOIN dbo.Sede S ON S.IdSede = U.IdSede
		INNER JOIN dbo.Universidad V ON V.IdUniversidad = S.IdUniversidad
		WHERE U.IdTipoUsuario = 1
			AND U.IdEstado IN (SELECT IdEstado FROM dbo.Estado WHERE Nombre = 'Publicado' OR (@VeEliminados = 1 AND Nombre = 'Eliminado'))
			AND (@IdCarrera = 0 OR U.IdCarrera = @IdCarrera)
			AND (@IdSede = 0 OR U.IdSede = @IdSede)
			AND (@IdUniversidad = 0 OR S.IdUniversidad = @IdUniversidad)
			AND (@FiltraFecha = 0 OR U.IdUsuario IN (SELECT UV.IdUsuario FROM dbo.UsuarioVacuna UV WHERE UV.Fecha BETWEEN @FechaVacunaDesde AND @FechaVacunaHasta))
		ORDER BY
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
			CASE WHEN @OrderBy = 12 THEN V.Nombre END DESC,
			U.IdUsuario
		OFFSET (@NumeroPagina - 1) * @TamanoPagina ROWS
		FETCH NEXT @TamanoPagina ROWS ONLY
		OPTION (RECOMPILE);
	ELSE
	BEGIN
		-- Una pasada por palabra, solo sobre quienes coinciden con las anteriores.
		-- Nombre pesa 3 y RUT 5.
		CREATE TABLE #Palabra (N INT NOT NULL, IdUsuario INT NOT NULL, EnNombre TINYINT NOT NULL, EnRut TINYINT NOT NULL);
		DECLARE @Id INT = 1, @Patron VARCHAR(8000), @SoloLetras BIT;
		WHILE 1 = 1
		BEGIN
			SET @Patron = NULL;
			SELECT @Patron = Patron, @SoloLetras = SoloLetras FROM @Buscador WHERE Id = @Id;
			IF @Patron IS NULL BREAK;
			INSERT INTO #Palabra (N, IdUsuario, EnNombre, EnRut)
			SELECT @Id, U.IdUsuario, X.EnNombre, X.EnRut
			FROM dbo.Usuario U
			INNER JOIN dbo.Sede S ON S.IdSede = U.IdSede
			CROSS APPLY (SELECT
					CASE WHEN U.Nombres COLLATE Modern_Spanish_BIN2 LIKE @Patron OR U.Apellidos COLLATE Modern_Spanish_BIN2 LIKE @Patron THEN 1 ELSE 0 END EnNombre,
					-- Una palabra con letras (salvo K) solo puede estar en un RUT con caracteres ajenos al formato.
					CASE WHEN @SoloLetras = 1 AND U.Rut COLLATE Modern_Spanish_BIN2 NOT LIKE '%[^0-9.Kk-]%' THEN 0
						WHEN REPLACE(REPLACE(U.Rut COLLATE Modern_Spanish_BIN2,'-',''),'.','') LIKE @Patron THEN 1 ELSE 0 END EnRut) X
			WHERE U.IdTipoUsuario = 1
				AND U.IdEstado IN (SELECT IdEstado FROM dbo.Estado WHERE Nombre = 'Publicado' OR (@VeEliminados = 1 AND Nombre = 'Eliminado'))
				AND (@IdCarrera = 0 OR U.IdCarrera = @IdCarrera)
				AND (@IdSede = 0 OR U.IdSede = @IdSede)
				AND (@IdUniversidad = 0 OR S.IdUniversidad = @IdUniversidad)
				AND (@FiltraFecha = 0 OR U.IdUsuario IN (SELECT UV.IdUsuario FROM dbo.UsuarioVacuna UV WHERE UV.Fecha BETWEEN @FechaVacunaDesde AND @FechaVacunaHasta))
				AND (X.EnNombre = 1 OR X.EnRut = 1)
				AND (@Id = 1 OR U.IdUsuario IN (SELECT A.IdUsuario FROM #Palabra A WHERE A.N = @Id - 1))
			OPTION (RECOMPILE);
			SET @Id += 1;
		END;

		-- Solo quienes coinciden con todas las palabras, una vez cada uno.
		CREATE TABLE #Coincide (IdUsuario INT NOT NULL PRIMARY KEY, Peso INT NOT NULL);
		INSERT INTO #Coincide (IdUsuario, Peso)
		SELECT IdUsuario,
			CASE WHEN SUM(EnNombre) > 0 THEN 3 ELSE 0 END + CASE WHEN SUM(EnRut) > 0 THEN 5 ELSE 0 END
		FROM #Palabra GROUP BY IdUsuario HAVING COUNT(*) = @Id - 1;

		INSERT INTO @Pagina (IdUsuario, Peso)
		SELECT U.IdUsuario, M.Peso
		FROM #Coincide M
		INNER JOIN dbo.Usuario U ON U.IdUsuario = M.IdUsuario
		INNER JOIN dbo.Carrera C ON C.IdCarrera = U.IdCarrera
		INNER JOIN dbo.Sede S ON S.IdSede = U.IdSede
		INNER JOIN dbo.Universidad V ON V.IdUniversidad = S.IdUniversidad
		ORDER BY M.Peso DESC,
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
			CASE WHEN @OrderBy = 12 THEN V.Nombre END DESC,
			U.IdUsuario
		OFFSET (@NumeroPagina - 1) * @TamanoPagina ROWS
		FETCH NEXT @TamanoPagina ROWS ONLY
		OPTION (RECOMPILE);
	END;

	SELECT
		U.IdUsuario,
		P.Peso,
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
		(SELECT COUNT(UV.IdUsuario) FROM dbo.UsuarioVacuna UV WHERE UV.IdUsuario = U.IdUsuario) AS Vacunas
	FROM @Pagina P
	INNER JOIN dbo.Usuario U ON U.IdUsuario = P.IdUsuario
	INNER JOIN dbo.Carrera C ON C.IdCarrera = U.IdCarrera
	INNER JOIN dbo.Sede S ON S.IdSede = U.IdSede
	INNER JOIN dbo.Universidad V ON V.IdUniversidad = S.IdUniversidad
	ORDER BY P.Orden;
END;
GO

CREATE OR ALTER PROCEDURE dbo.spSel_Usuario_Total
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

	DECLARE @VeEliminados BIT = 1, @FiltraFecha BIT = 1, @SinTexto BIT = 0;
	IF EXISTS (SELECT 1 FROM dbo.Usuario WHERE IdUsuario = @IdUsuario AND IdTipoUsuario IN (1,2))
		SET @VeEliminados = 0;

	IF @FechaVacunaDesde = '' AND @FechaVacunaHasta = ''
		SET @FiltraFecha = 0;
	IF @FechaVacunaDesde = '' SET @FechaVacunaDesde = '1900-01-01';
	IF @FechaVacunaHasta = '' SET @FechaVacunaHasta = '9999-01-01';

	DECLARE @Buscador TABLE (Id INT IDENTITY(1,1) PRIMARY KEY, Patron VARCHAR(8000), SoloLetras BIT);
	INSERT INTO @Buscador (Patron, SoloLetras)
	SELECT dbo.Fn_PatronBusqueda(P.Palabra), CASE WHEN P.Palabra COLLATE Modern_Spanish_BIN2 LIKE '%[a-jl-zA-JL-Z]%' THEN 1 ELSE 0 END
	FROM (SELECT DISTINCT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(value,'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'),'-',''),'.','') Palabra
		FROM STRING_SPLIT(@Busqueda, ' ')) P
	ORDER BY DATALENGTH(P.Palabra) DESC;
	-- Los espacios de más no son palabras.
	DELETE FROM @Buscador WHERE Patron = '%%' AND Id > 1;

	IF NOT EXISTS (SELECT 1 FROM @Buscador WHERE Patron <> '%%')
		AND EXISTS (SELECT 1 FROM @Buscador)
		AND NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE Rut IS NULL)
		SET @SinTexto = 1;

	IF @SinTexto = 1
		SELECT COUNT(U.IdUsuario)
		FROM dbo.Usuario U
		INNER JOIN dbo.Carrera C ON C.IdCarrera = U.IdCarrera
		INNER JOIN dbo.Sede S ON S.IdSede = U.IdSede
		INNER JOIN dbo.Universidad V ON V.IdUniversidad = S.IdUniversidad
		WHERE U.IdTipoUsuario = 1
			AND U.IdEstado IN (SELECT IdEstado FROM dbo.Estado WHERE Nombre = 'Publicado' OR (@VeEliminados = 1 AND Nombre = 'Eliminado'))
			AND (@IdCarrera = 0 OR U.IdCarrera = @IdCarrera)
			AND (@IdSede = 0 OR U.IdSede = @IdSede)
			AND (@IdUniversidad = 0 OR S.IdUniversidad = @IdUniversidad)
			AND (@FiltraFecha = 0 OR U.IdUsuario IN (SELECT UV.IdUsuario FROM dbo.UsuarioVacuna UV WHERE UV.Fecha BETWEEN @FechaVacunaDesde AND @FechaVacunaHasta))
		OPTION (RECOMPILE);
	ELSE
	BEGIN
		-- Una pasada por palabra, solo sobre quienes coinciden con las anteriores.
		-- Nombre pesa 3 y RUT 5.
		CREATE TABLE #Palabra (N INT NOT NULL, IdUsuario INT NOT NULL, EnNombre TINYINT NOT NULL, EnRut TINYINT NOT NULL);
		DECLARE @Id INT = 1, @Patron VARCHAR(8000), @SoloLetras BIT;
		WHILE 1 = 1
		BEGIN
			SET @Patron = NULL;
			SELECT @Patron = Patron, @SoloLetras = SoloLetras FROM @Buscador WHERE Id = @Id;
			IF @Patron IS NULL BREAK;
			INSERT INTO #Palabra (N, IdUsuario, EnNombre, EnRut)
			SELECT @Id, U.IdUsuario, X.EnNombre, X.EnRut
			FROM dbo.Usuario U
			INNER JOIN dbo.Sede S ON S.IdSede = U.IdSede
			CROSS APPLY (SELECT
					CASE WHEN U.Nombres COLLATE Modern_Spanish_BIN2 LIKE @Patron OR U.Apellidos COLLATE Modern_Spanish_BIN2 LIKE @Patron THEN 1 ELSE 0 END EnNombre,
					-- Una palabra con letras (salvo K) solo puede estar en un RUT con caracteres ajenos al formato.
					CASE WHEN @SoloLetras = 1 AND U.Rut COLLATE Modern_Spanish_BIN2 NOT LIKE '%[^0-9.Kk-]%' THEN 0
						WHEN REPLACE(REPLACE(U.Rut COLLATE Modern_Spanish_BIN2,'-',''),'.','') LIKE @Patron THEN 1 ELSE 0 END EnRut) X
			WHERE U.IdTipoUsuario = 1
				AND U.IdEstado IN (SELECT IdEstado FROM dbo.Estado WHERE Nombre = 'Publicado' OR (@VeEliminados = 1 AND Nombre = 'Eliminado'))
				AND (@IdCarrera = 0 OR U.IdCarrera = @IdCarrera)
				AND (@IdSede = 0 OR U.IdSede = @IdSede)
				AND (@IdUniversidad = 0 OR S.IdUniversidad = @IdUniversidad)
				AND (@FiltraFecha = 0 OR U.IdUsuario IN (SELECT UV.IdUsuario FROM dbo.UsuarioVacuna UV WHERE UV.Fecha BETWEEN @FechaVacunaDesde AND @FechaVacunaHasta))
				AND (X.EnNombre = 1 OR X.EnRut = 1)
				AND (@Id = 1 OR U.IdUsuario IN (SELECT A.IdUsuario FROM #Palabra A WHERE A.N = @Id - 1))
			OPTION (RECOMPILE);
			SET @Id += 1;
		END;

		-- Solo quienes coinciden con todas las palabras, una vez cada uno.
		CREATE TABLE #Coincide (IdUsuario INT NOT NULL PRIMARY KEY, Peso INT NOT NULL);
		INSERT INTO #Coincide (IdUsuario, Peso)
		SELECT IdUsuario,
			CASE WHEN SUM(EnNombre) > 0 THEN 3 ELSE 0 END + CASE WHEN SUM(EnRut) > 0 THEN 5 ELSE 0 END
		FROM #Palabra GROUP BY IdUsuario HAVING COUNT(*) = @Id - 1;

		SELECT COUNT(M.IdUsuario)
		FROM #Coincide M
		INNER JOIN dbo.Usuario U ON U.IdUsuario = M.IdUsuario
		INNER JOIN dbo.Carrera C ON C.IdCarrera = U.IdCarrera;
	END;
END;
GO

-- Búsqueda anterior al paginado (acción LoadResultados).
CREATE OR ALTER PROCEDURE dbo.spSel_Usuario
@Busqueda VARCHAR(500) = '',
@Filtros XML = '',
@IdUsuario INT
AS
BEGIN
	SET NOCOUNT ON;

	DECLARE @VeEliminados BIT = 1;
	IF EXISTS (SELECT 1 FROM dbo.Usuario WHERE IdUsuario = @IdUsuario AND IdTipoUsuario IN (1,2))
		SET @VeEliminados = 0;

	/*	TipoFiltro: 1=Universidad, 2=Sede, 3=Carrera. Valor 0 = sin filtro. */
	DECLARE @DatosFiltros TABLE (IdTipoFiltro INT, Valor INT);
	INSERT INTO @DatosFiltros (IdTipoFiltro, Valor)
	SELECT x.v.value('idtipo[1]','INT'), x.v.value('valor[1]','VARCHAR(MAX)')
	FROM @Filtros.nodes('/data/row') x(v);
	INSERT INTO @DatosFiltros (IdTipoFiltro, Valor)
	SELECT T.Id, 0 FROM (VALUES (1),(2),(3)) T(Id)
	WHERE NOT EXISTS (SELECT 1 FROM @DatosFiltros D WHERE D.IdTipoFiltro = T.Id);

	DECLARE @Buscador TABLE (Id INT IDENTITY(1,1) PRIMARY KEY, Patron VARCHAR(8000), SoloLetras BIT);
	INSERT INTO @Buscador (Patron, SoloLetras)
	SELECT dbo.Fn_PatronBusqueda(P.Palabra), CASE WHEN P.Palabra COLLATE Modern_Spanish_BIN2 LIKE '%[a-jl-zA-JL-Z]%' THEN 1 ELSE 0 END
	FROM (SELECT DISTINCT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(value,'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'),'-',''),'.','') Palabra
		FROM STRING_SPLIT(@Busqueda, ' ')) P
	ORDER BY DATALENGTH(P.Palabra) DESC;
	-- Los espacios de más no son palabras.
	DELETE FROM @Buscador WHERE Patron = '%%' AND Id > 1;

	-- Una pasada por palabra, solo sobre quienes coinciden con las anteriores.
	-- Nombre pesa 3 y RUT 5.
	CREATE TABLE #Palabra (N INT NOT NULL, IdUsuario INT NOT NULL, EnNombre TINYINT NOT NULL, EnRut TINYINT NOT NULL);
	DECLARE @Id INT = 1, @Patron VARCHAR(8000), @SoloLetras BIT;
	WHILE 1 = 1
	BEGIN
		SET @Patron = NULL;
		SELECT @Patron = Patron, @SoloLetras = SoloLetras FROM @Buscador WHERE Id = @Id;
		IF @Patron IS NULL BREAK;
		INSERT INTO #Palabra (N, IdUsuario, EnNombre, EnRut)
		SELECT @Id, U.IdUsuario, X.EnNombre, X.EnRut
		FROM dbo.Usuario U
		INNER JOIN dbo.Sede S ON S.IdSede = U.IdSede
		INNER JOIN @DatosFiltros F1 ON F1.IdTipoFiltro = 1 AND F1.Valor IN (0, S.IdUniversidad)
		INNER JOIN @DatosFiltros F2 ON F2.IdTipoFiltro = 2 AND F2.Valor IN (0, U.IdSede)
		INNER JOIN @DatosFiltros F3 ON F3.IdTipoFiltro = 3 AND F3.Valor IN (0, U.IdCarrera)
		CROSS APPLY (SELECT
				CASE WHEN U.Nombres COLLATE Modern_Spanish_BIN2 LIKE @Patron OR U.Apellidos COLLATE Modern_Spanish_BIN2 LIKE @Patron THEN 1 ELSE 0 END EnNombre,
				-- Una palabra con letras (salvo K) solo puede estar en un RUT con caracteres ajenos al formato.
				CASE WHEN @SoloLetras = 1 AND U.Rut COLLATE Modern_Spanish_BIN2 NOT LIKE '%[^0-9.Kk-]%' THEN 0
					WHEN REPLACE(REPLACE(U.Rut COLLATE Modern_Spanish_BIN2,'-',''),'.','') LIKE @Patron THEN 1 ELSE 0 END EnRut) X
		WHERE U.IdTipoUsuario = 1
			AND U.IdEstado IN (SELECT IdEstado FROM dbo.Estado WHERE Nombre = 'Publicado' OR (@VeEliminados = 1 AND Nombre = 'Eliminado'))
			AND (X.EnNombre = 1 OR X.EnRut = 1)
			AND (@Id = 1 OR U.IdUsuario IN (SELECT A.IdUsuario FROM #Palabra A WHERE A.N = @Id - 1))
		OPTION (RECOMPILE);
		SET @Id += 1;
	END;

	-- Solo quienes coinciden con todas las palabras, una vez cada uno.
	CREATE TABLE #Coincide (IdUsuario INT NOT NULL PRIMARY KEY, Peso INT NOT NULL);
	INSERT INTO #Coincide (IdUsuario, Peso)
	SELECT IdUsuario,
		CASE WHEN SUM(EnNombre) > 0 THEN 3 ELSE 0 END + CASE WHEN SUM(EnRut) > 0 THEN 5 ELSE 0 END
	FROM #Palabra GROUP BY IdUsuario HAVING COUNT(*) = @Id - 1;

	SELECT T.IdUsuario, T.Peso, T.Nombres, T.Apellidos, T.Rut,
		CASE
			WHEN LEFT(T.FechaNacimiento,4) = '1900' THEN ''
			ELSE T.FechaNacimiento
		END FechaNacimiento,
		T.IdCarrera, T.Carrera, T.IdSede, T.Sede, T.Universidad,
		(SELECT COUNT(UV.IdUsuario) FROM dbo.UsuarioVacuna UV WHERE UV.IdUsuario = T.IdUsuario) AS Vacunas
	FROM (
		SELECT TOP 5000 U.IdUsuario, M.Peso, U.Nombres, U.Apellidos, U.Rut, U.FechaNacimiento,
			U.IdCarrera, C.Nombre Carrera, U.IdSede, S.Nombre Sede, V.Nombre Universidad
		FROM #Coincide M
		INNER JOIN dbo.Usuario U ON U.IdUsuario = M.IdUsuario
		INNER JOIN dbo.Carrera C ON C.IdCarrera = U.IdCarrera
		INNER JOIN dbo.Sede S ON S.IdSede = U.IdSede
		INNER JOIN dbo.Universidad V ON V.IdUniversidad = S.IdUniversidad
		ORDER BY M.Peso DESC, U.Apellidos, U.Nombres, U.IdUsuario
	) T
	ORDER BY T.Peso DESC, T.Apellidos, T.Nombres, T.IdUsuario
	OPTION (RECOMPILE);
END;
GO

EXEC sys.sp_updateextendedproperty @name=N'AVX.Rendimiento.Version',@value='003';
SELECT 'Búsqueda 003 instalada' Resultado;
GO
