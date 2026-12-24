/* Rendimiento de consultas - 002
 * Requiere SQL Server 2016 SP1+, compatibilidad 130+ y ejecución como db_owner.
 * No modifica filas ni columnas: solo crea índices y reemplaza procedimientos de
 * lectura, con las mismas firmas, columnas y resultados. Se puede reejecutar.
 * Reversa: 002_rendimiento_consultas_reversa.sql
 */
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF TRY_CONVERT(int,SERVERPROPERTY('ProductMajorVersion'))<13 THROW 51200,'Se requiere SQL Server 2016 o superior.',1;
IF (SELECT compatibility_level FROM sys.databases WHERE database_id=DB_ID())<130 THROW 51201,'Se requiere nivel de compatibilidad 130 o superior.',1;
IF OBJECT_ID(N'dbo.Usuario',N'U') IS NULL OR OBJECT_ID(N'dbo.UsuarioVacuna',N'U') IS NULL OR OBJECT_ID(N'dbo.spSel_Usuario_Paginado',N'P') IS NULL
 THROW 51202,'Esta base no corresponde a la aplicación de certificados.',1;
GO

/* ---------- Índices ---------- */

-- Búsqueda exacta por RUT (spSel_Usuario_Rut).
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Usuario') AND name=N'IX_Usuario_Rut')
 CREATE NONCLUSTERED INDEX IX_Usuario_Rut ON dbo.Usuario(Rut);
-- Conteos y filtros por sede, universidad y carrera.
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Usuario') AND name=N'IX_Usuario_Filtros')
 CREATE NONCLUSTERED INDEX IX_Usuario_Filtros ON dbo.Usuario(IdTipoUsuario,IdSede,IdCarrera,IdEstado);
-- Listado de alumnos en su orden predeterminado y búsqueda por texto.
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Usuario') AND name=N'IX_Usuario_Listado')
 CREATE NONCLUSTERED INDEX IX_Usuario_Listado ON dbo.Usuario(IdTipoUsuario,Nombres,IdUsuario) INCLUDE(Apellidos,Rut,IdSede,IdCarrera,IdEstado);
-- Editar y quitar una dosis: la tabla no tiene clave primaria.
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.UsuarioVacuna') AND name=N'IX_UsuarioVacuna_IdUsuarioVacuna')
 CREATE NONCLUSTERED INDEX IX_UsuarioVacuna_IdUsuarioVacuna ON dbo.UsuarioVacuna(IdUsuarioVacuna);
-- Conteo de usos por vacuna.
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.UsuarioVacuna') AND name=N'IX_UsuarioVacuna_IdVacuna')
 CREATE NONCLUSTERED INDEX IX_UsuarioVacuna_IdVacuna ON dbo.UsuarioVacuna(IdVacuna);
-- Filtro por fecha de vacunación.
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.UsuarioVacuna') AND name=N'IX_UsuarioVacuna_Fecha')
 CREATE NONCLUSTERED INDEX IX_UsuarioVacuna_Fecha ON dbo.UsuarioVacuna(Fecha) INCLUDE(IdUsuario);
GO

/* ---------- Búsqueda de alumnos ---------- */

/* Convierte una palabra buscada en un patrón LIKE para comparar en binario contra
 * la columna original: 'jose' -> '%[jJ][oOóÓ][sS][eEéÉ]%'. Equivale a ignorar
 * mayúsculas y tildes sin normalizar cada fila. Conserva % y _ como comodines. */
CREATE OR ALTER FUNCTION dbo.Fn_PatronBusqueda(@Palabra varchar(500))
RETURNS varchar(8000)
WITH SCHEMABINDING
AS
BEGIN
 DECLARE @Patron varchar(8000)='%',@i int=1,@c char(1),@Largo int=DATALENGTH(@Palabra);
 WHILE @i<=@Largo
 BEGIN
  SET @c=LOWER(SUBSTRING(@Palabra,@i,1));
  SET @Patron+=CASE
   WHEN @c COLLATE Modern_Spanish_BIN2 IN('a','á') THEN '[aAáÁ]'
   WHEN @c COLLATE Modern_Spanish_BIN2 IN('e','é') THEN '[eEéÉ]'
   WHEN @c COLLATE Modern_Spanish_BIN2 IN('i','í') THEN '[iIíÍ]'
   WHEN @c COLLATE Modern_Spanish_BIN2 IN('o','ó') THEN '[oOóÓ]'
   WHEN @c COLLATE Modern_Spanish_BIN2 IN('u','ú') THEN '[uUúÚ]'
   WHEN @c COLLATE Modern_Spanish_BIN2 IN('1','¹') THEN '[1¹]'
   WHEN @c COLLATE Modern_Spanish_BIN2 IN('2','²') THEN '[2²]'
   WHEN @c COLLATE Modern_Spanish_BIN2 IN('3','³') THEN '[3³]'
   WHEN @c='[' THEN '[[]'
   WHEN UPPER(@c) COLLATE Modern_Spanish_BIN2<>@c COLLATE Modern_Spanish_BIN2 THEN '['+@c+UPPER(@c)+']'
   ELSE @c END;
  SET @i+=1;
 END;
 RETURN @Patron+'%';
END;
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
		FROM STRING_SPLIT(@Busqueda, ' ')) P;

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
		FETCH NEXT (@TamanoPagina - 1) ROWS ONLY
		OPTION (RECOMPILE);
	ELSE
	BEGIN
		-- Una pasada por palabra. Nombre pesa 3 y RUT 5.
		CREATE TABLE #Palabra (IdUsuario INT NOT NULL, EnNombre TINYINT NOT NULL, EnRut TINYINT NOT NULL);
		DECLARE @Id INT = 1, @Patron VARCHAR(8000), @SoloLetras BIT;
		WHILE 1 = 1
		BEGIN
			SET @Patron = NULL;
			SELECT @Patron = Patron, @SoloLetras = SoloLetras FROM @Buscador WHERE Id = @Id;
			IF @Patron IS NULL BREAK;
			INSERT INTO #Palabra (IdUsuario, EnNombre, EnRut)
			SELECT U.IdUsuario, X.EnNombre, X.EnRut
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
			OPTION (RECOMPILE);
			SET @Id += 1;
		END;

		-- Veces: un alumno que coincide con varias palabras aparece repetido, igual que
		-- en la versión anterior.
		CREATE TABLE #Coincide (IdUsuario INT NOT NULL PRIMARY KEY, Peso INT NOT NULL, Veces INT NOT NULL);
		INSERT INTO #Coincide (IdUsuario, Peso, Veces)
		SELECT IdUsuario,
			CASE WHEN SUM(EnNombre) > 0 THEN 3 ELSE 0 END + CASE WHEN SUM(EnRut) > 0 THEN 5 ELSE 0 END,
			CASE WHEN SUM(EnNombre) > 1 THEN SUM(EnNombre) ELSE 1 END * CASE WHEN SUM(EnRut) > 1 THEN SUM(EnRut) ELSE 1 END
		FROM #Palabra GROUP BY IdUsuario;

		DECLARE @Repite TABLE (N INT PRIMARY KEY);
		INSERT INTO @Repite (N)
		SELECT TOP (ISNULL((SELECT MAX(Veces) FROM #Coincide), 0)) ROW_NUMBER() OVER (ORDER BY (SELECT NULL))
		FROM sys.all_columns A CROSS JOIN sys.all_columns B;

		INSERT INTO @Pagina (IdUsuario, Peso)
		SELECT U.IdUsuario, M.Peso
		FROM #Coincide M
		INNER JOIN @Repite R ON R.N <= M.Veces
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
		FETCH NEXT (@TamanoPagina - 1) ROWS ONLY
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
		FROM STRING_SPLIT(@Busqueda, ' ')) P;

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
		-- Una pasada por palabra. Nombre pesa 3 y RUT 5.
		CREATE TABLE #Palabra (IdUsuario INT NOT NULL, EnNombre TINYINT NOT NULL, EnRut TINYINT NOT NULL);
		DECLARE @Id INT = 1, @Patron VARCHAR(8000), @SoloLetras BIT;
		WHILE 1 = 1
		BEGIN
			SET @Patron = NULL;
			SELECT @Patron = Patron, @SoloLetras = SoloLetras FROM @Buscador WHERE Id = @Id;
			IF @Patron IS NULL BREAK;
			INSERT INTO #Palabra (IdUsuario, EnNombre, EnRut)
			SELECT U.IdUsuario, X.EnNombre, X.EnRut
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
			OPTION (RECOMPILE);
			SET @Id += 1;
		END;

		-- Veces: un alumno que coincide con varias palabras aparece repetido, igual que
		-- en la versión anterior.
		CREATE TABLE #Coincide (IdUsuario INT NOT NULL PRIMARY KEY, Peso INT NOT NULL, Veces INT NOT NULL);
		INSERT INTO #Coincide (IdUsuario, Peso, Veces)
		SELECT IdUsuario,
			CASE WHEN SUM(EnNombre) > 0 THEN 3 ELSE 0 END + CASE WHEN SUM(EnRut) > 0 THEN 5 ELSE 0 END,
			CASE WHEN SUM(EnNombre) > 1 THEN SUM(EnNombre) ELSE 1 END * CASE WHEN SUM(EnRut) > 1 THEN SUM(EnRut) ELSE 1 END
		FROM #Palabra GROUP BY IdUsuario;

		SELECT ISNULL(SUM(M.Veces), 0)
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
		FROM STRING_SPLIT(@Busqueda, ' ')) P;

	-- Una pasada por palabra. Nombre pesa 3 y RUT 5.
	CREATE TABLE #Palabra (IdUsuario INT NOT NULL, EnNombre TINYINT NOT NULL, EnRut TINYINT NOT NULL);
	DECLARE @Id INT = 1, @Patron VARCHAR(8000), @SoloLetras BIT;
	WHILE 1 = 1
	BEGIN
		SET @Patron = NULL;
		SELECT @Patron = Patron, @SoloLetras = SoloLetras FROM @Buscador WHERE Id = @Id;
		IF @Patron IS NULL BREAK;
		INSERT INTO #Palabra (IdUsuario, EnNombre, EnRut)
		SELECT U.IdUsuario, X.EnNombre, X.EnRut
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
		OPTION (RECOMPILE);
		SET @Id += 1;
	END;

	-- Veces: un alumno que coincide con varias palabras aparece repetido, igual que
	-- en la versión anterior.
	CREATE TABLE #Coincide (IdUsuario INT NOT NULL PRIMARY KEY, Peso INT NOT NULL, Veces INT NOT NULL);
	INSERT INTO #Coincide (IdUsuario, Peso, Veces)
	SELECT IdUsuario,
		CASE WHEN SUM(EnNombre) > 0 THEN 3 ELSE 0 END + CASE WHEN SUM(EnRut) > 0 THEN 5 ELSE 0 END,
		CASE WHEN SUM(EnNombre) > 1 THEN SUM(EnNombre) ELSE 1 END * CASE WHEN SUM(EnRut) > 1 THEN SUM(EnRut) ELSE 1 END
	FROM #Palabra GROUP BY IdUsuario;

	DECLARE @Repite TABLE (N INT PRIMARY KEY);
	INSERT INTO @Repite (N)
	SELECT TOP (ISNULL((SELECT MAX(Veces) FROM #Coincide), 0)) ROW_NUMBER() OVER (ORDER BY (SELECT NULL))
	FROM sys.all_columns A CROSS JOIN sys.all_columns B;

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
		INNER JOIN @Repite R ON R.N <= M.Veces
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

/* ---------- RUT e ingreso ---------- */

-- El RUT se formatea una vez, no por cada fila de la tabla.
CREATE OR ALTER PROCEDURE dbo.spSel_Usuario_Rut
@Rut VARCHAR(15)
AS
BEGIN
	SET NOCOUNT ON;

	DECLARE @RutFormateado VARCHAR(15) = dbo.Fn_FormatearRut(@Rut);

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
	FROM dbo.Usuario U
	INNER JOIN dbo.Carrera C ON C.IdCarrera = U.IdCarrera
	INNER JOIN dbo.Sede S ON S.IdSede = U.IdSede
	INNER JOIN dbo.Universidad W ON W.IdUniversidad = S.IdUniversidad
	WHERE U.Rut = @RutFormateado
	ORDER BY U.IdUsuario;
END;
GO

-- La collation ya ignora mayúsculas: sin LOWER() se usa el índice de Username.
CREATE OR ALTER PROCEDURE dbo.spRec_Usuario_Autentificar
@Usuario VARCHAR(50),
@Clave VARCHAR(200)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT U.IdUsuario, U.Username, U.IdTipoUsuario, V.IdUniversidad
	FROM dbo.Usuario U
	LEFT JOIN dbo.Sede S ON S.IdSede = U.IdSede
	LEFT JOIN dbo.Universidad V ON V.IdUniversidad = S.IdUniversidad
	WHERE U.Username = @Usuario
		AND U.Password = HASHBYTES('SHA1', @Clave)
		AND U.IdEstado = 1
	ORDER BY U.IdUsuario;
END;
GO

/* ---------- Sedes: se cuenta primero y se une después ---------- */

CREATE OR ALTER PROCEDURE dbo.spSel_Sede
@IdUniversidad INT = NULL
AS
BEGIN
	SET NOCOUNT ON;

	IF @IdUniversidad IS NOT NULL
		-- Perfil Docente
		SELECT S.IdSede, S.Nombre, COUNT(U.IdSede) AS Cantidad
		FROM dbo.Sede S
		INNER JOIN dbo.Usuario U ON U.IdSede = S.IdSede AND U.IdTipoUsuario = 1
		WHERE S.IdUniversidad = @IdUniversidad
			AND U.IdEstado = (SELECT IdEstado FROM dbo.Estado WHERE Nombre = 'Publicado')
		GROUP BY S.IdSede, S.Nombre
		ORDER BY S.Nombre, S.IdSede;
	ELSE
	BEGIN
		-- Perfil Administrador
		DECLARE @Usos TABLE (IdSede INT PRIMARY KEY, Cantidad INT NOT NULL);
		INSERT INTO @Usos (IdSede, Cantidad)
		SELECT G.IdSede, SUM(G.Cantidad)
		FROM (SELECT IdSede, IdEstado, COUNT(*) Cantidad
			FROM dbo.Usuario
			WHERE IdTipoUsuario = 1 AND IdSede IS NOT NULL
			GROUP BY IdSede, IdEstado) G
		WHERE G.IdEstado IN (SELECT IdEstado FROM dbo.Estado WHERE Nombre = 'Publicado' OR Nombre = 'Eliminado')
		GROUP BY G.IdSede;

		SELECT S.IdSede, S.Nombre, V.Nombre AS Universidad, ISNULL(N.Cantidad, 0) AS Cantidad
		FROM dbo.Sede S
		LEFT JOIN dbo.Universidad V ON V.IdUniversidad = S.IdUniversidad
		LEFT JOIN @Usos N ON N.IdSede = S.IdSede
		WHERE S.IdEstado NOT IN (SELECT IdEstado FROM dbo.Estado WHERE Nombre = 'Removido')
		ORDER BY S.Nombre, S.IdSede;
	END;
END;
GO

IF (SELECT COUNT(*) FROM sys.indexes WHERE name IN(N'IX_Usuario_Rut',N'IX_Usuario_Filtros',N'IX_Usuario_Listado',
 N'IX_UsuarioVacuna_IdUsuarioVacuna',N'IX_UsuarioVacuna_IdVacuna',N'IX_UsuarioVacuna_Fecha'))<>6
 OR OBJECT_ID(N'dbo.Fn_PatronBusqueda',N'FN') IS NULL THROW 51203,'La instalación quedó incompleta; revise los mensajes anteriores.',1;
IF EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Rendimiento.Version')
 EXEC sys.sp_updateextendedproperty @name=N'AVX.Rendimiento.Version',@value='002';
ELSE EXEC sys.sp_addextendedproperty @name=N'AVX.Rendimiento.Version',@value='002';
SELECT 'Rendimiento 002 instalado' Resultado;
GO
