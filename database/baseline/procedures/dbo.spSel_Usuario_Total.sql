SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
create PROCEDURE [dbo].[spSel_Usuario_Total]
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
