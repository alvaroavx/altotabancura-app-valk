#!/usr/bin/env bash
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
database_override="${APP_DB_NAME:-}"; base_url_override="${APP_BASE_URL:-}"
set -a; source .env; set +a
[[ -z "$database_override" ]] || APP_DB_NAME="$database_override"
[[ -z "$base_url_override" ]] || APP_BASE_URL="$base_url_override"
source tests/lib/require-disposable.sh
valk_require_disposable
docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" \
 -e "TEST_ADMIN_PASSWORD=${TEST_ADMIN_PASSWORD:-AltoLocal2026!}" \
 -e "TEST_STUDENT_PASSWORD=${TEST_STUDENT_PASSWORD:-9999}" \
 -e "TEST_TEACHER_PASSWORD=${TEST_TEACHER_PASSWORD:-DocenteLocal2026!}" \
 sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b -d "$APP_DB_NAME" <<'SQL'
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
DECLARE @run varchar(32)=(SELECT CONVERT(varchar(32),value) FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Valk.TestRun');
IF @run IS NULL THROW 51000,'Base sin marca de prueba.',1;
IF OBJECT_ID(N'dbo.ValkTestFixture',N'U') IS NULL
BEGIN
  IF EXISTS(SELECT 1 FROM dbo.Usuario WHERE Username IN ('admin.prueba@local.test','docente.prueba@local.test','docente.b.prueba@local.test','99999991','99999992','99999993','99999995','99999996','99999997','99999998','99999999') OR Rut IN ('99.999.991-3','99.999.992-1','99.999.993-K','99.999.994-8','99.999.995-6','99.999.996-4','99.999.997-2','99.999.998-0','99.999.989-1','99.999.988-2','99.999.987-3'))
    THROW 51001,'Colisión de identidad de fixture; no se modificó ningún usuario.',1;
  IF EXISTS(SELECT 1 FROM dbo.Universidad WHERE Nombre IN ('VALK QA Universidad A','VALK QA Universidad B')) OR EXISTS(SELECT 1 FROM dbo.Carrera WHERE Nombre='VALK QA Carrera') OR EXISTS(SELECT 1 FROM dbo.Vacuna WHERE Vacuna='VALK QA Vacuna sintética')
    THROW 51002,'Colisión de catálogo de fixture.',1;
  CREATE TABLE dbo.ValkTestFixture (RunId varchar(32) NOT NULL, Kind varchar(20) NOT NULL, FixtureKey varchar(50) NOT NULL, EntityId int NOT NULL, CONSTRAINT PK_ValkTestFixture PRIMARY KEY(Kind,FixtureKey));
  DECLARE @ua int,@ub int,@sa int,@sb int,@career int,@vaccine int,@id int;
  INSERT dbo.Universidad(Nombre,NombreLargo,IdEstado) VALUES('VALK QA Universidad A','VALK QA Universidad A',1); SET @ua=SCOPE_IDENTITY();
  INSERT dbo.Universidad(Nombre,NombreLargo,IdEstado) VALUES('VALK QA Universidad B','VALK QA Universidad B',1); SET @ub=SCOPE_IDENTITY();
  INSERT dbo.Sede(IdUniversidad,Nombre,IdEstado) VALUES(@ua,'VALK QA Sede A',1); SET @sa=SCOPE_IDENTITY();
  INSERT dbo.Sede(IdUniversidad,Nombre,IdEstado) VALUES(@ub,'VALK QA Sede B',1); SET @sb=SCOPE_IDENTITY();
  INSERT dbo.Carrera(Nombre,IdEstado) VALUES('VALK QA Carrera',1); SET @career=SCOPE_IDENTITY();
  INSERT dbo.Vacuna(Vacuna,Folio,IdEstado) VALUES('VALK QA Vacuna sintética','QA-LOTE',1); SET @vaccine=SCOPE_IDENTITY();
  INSERT dbo.ValkTestFixture VALUES(@run,'university','A',@ua),(@run,'university','B',@ub),(@run,'site','A',@sa),(@run,'site','B',@sb),(@run,'career','QA',@career),(@run,'vaccine','QA',@vaccine);
  DECLARE @users TABLE (username varchar(50),first_name varchar(50),last_name varchar(50),rut varchar(15),profile int,site int);
  INSERT @users VALUES ('admin.prueba@local.test','Admin','Prueba','99.999.998-0',3,@sa),('docente.prueba@local.test','Docente','Prueba Local','99.999.994-8',2,@sa),('docente.b.prueba@local.test','Docente','Prueba Universidad B','99.999.996-4',2,@sb),('99999991','Alumno','Prueba Uno','99.999.991-3',1,@sa),('99999992','Alumno','Prueba Dos','99.999.992-1',1,@sa),('99999993','Alumno','Prueba Tres','99.999.993-K',1,@sa),('99999995','Alumno','Prueba B Uno','99.999.995-6',1,@sb),('99999996','Alumno','Prueba B Dos','99.999.997-2',1,@sb),('99999997','Alumno','Prueba Cuatro','99.999.989-1',1,@sa),('99999998','Alumno','Prueba Cinco','99.999.988-2',1,@sa),('99999999','Alumno','Prueba Seis','99.999.987-3',1,@sa);
  DECLARE @username varchar(50),@first varchar(50),@last varchar(50),@rut varchar(15),@profile int,@site int,@pass varchar(200);
  DECLARE fixtures CURSOR LOCAL FAST_FORWARD FOR SELECT username,first_name,last_name,rut,profile,site FROM @users;
  OPEN fixtures; FETCH NEXT FROM fixtures INTO @username,@first,@last,@rut,@profile,@site;
  WHILE @@FETCH_STATUS=0
  BEGIN
    SET @pass=CASE @profile WHEN 3 THEN '$(TEST_ADMIN_PASSWORD)' WHEN 2 THEN '$(TEST_TEACHER_PASSWORD)' ELSE '$(TEST_STUDENT_PASSWORD)' END;
    INSERT dbo.Usuario(Nombres,Apellidos,Username,Password,IdSede,IdTipoUsuario,Rut,IdCarrera,FechaNacimiento,IdEstado)
    VALUES(@first,@last,@username,CONVERT(varchar(200),HASHBYTES('SHA1',@pass),0),@site,@profile,@rut,@career,'01-01-2000',1);
    SET @id=SCOPE_IDENTITY(); INSERT dbo.ValkTestFixture VALUES(@run,'user',@username,@id);
    FETCH NEXT FROM fixtures INTO @username,@first,@last,@rut,@profile,@site;
  END;
  CLOSE fixtures; DEALLOCATE fixtures;
END;
IF EXISTS(SELECT 1 FROM dbo.ValkTestFixture WHERE RunId<>@run) OR (SELECT COUNT(*) FROM dbo.ValkTestFixture WHERE Kind='user')<>11 THROW 51003,'Propiedad de fixtures inconsistente.',1;
IF EXISTS(SELECT 1 FROM dbo.ValkTestFixture f LEFT JOIN dbo.Usuario u ON u.IdUsuario=f.EntityId AND u.Username=f.FixtureKey WHERE f.Kind='user' AND u.IdUsuario IS NULL) THROW 51004,'Identidad de fixture alterada.',1;
DECLARE @vac int=(SELECT EntityId FROM dbo.ValkTestFixture WHERE Kind='vaccine' AND FixtureKey='QA');
DELETE uv FROM dbo.UsuarioVacuna uv JOIN dbo.ValkTestFixture f ON f.Kind='user' AND f.EntityId=uv.IdUsuario WHERE f.FixtureKey IN ('99999991','99999992','99999993','99999995','99999996','99999997','99999998','99999999');
INSERT dbo.UsuarioVacuna(IdVacuna,IdUsuario,Fecha,Numero,Observacion)
SELECT @vac,f.EntityId,DATEADD(day,n.n-1,CONVERT(date,'2020-01-01')),n.n,'' FROM dbo.ValkTestFixture f CROSS JOIN (VALUES(1),(2),(3)) n(n)
WHERE f.Kind='user' AND n.n<=CASE f.FixtureKey WHEN '99999991' THEN 1 WHEN '99999992' THEN 2 WHEN '99999993' THEN 3 WHEN '99999995' THEN 1 WHEN '99999997' THEN 1 WHEN '99999998' THEN 1 WHEN '99999999' THEN 1 ELSE 0 END;
UPDATE u SET Password=CONVERT(varchar(200),HASHBYTES('SHA1',CASE u.IdTipoUsuario WHEN 3 THEN '$(TEST_ADMIN_PASSWORD)' WHEN 2 THEN '$(TEST_TEACHER_PASSWORD)' ELSE '$(TEST_STUDENT_PASSWORD)' END),0),IdEstado=1
FROM dbo.Usuario u JOIN dbo.ValkTestFixture f ON f.Kind='user' AND f.EntityId=u.IdUsuario;
COMMIT TRANSACTION;
PRINT 'Fixtures de la ejecución preparados.';
GO
SQL
