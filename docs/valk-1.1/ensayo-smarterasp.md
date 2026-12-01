# Valk 1.1 · Verificación en SmarterASP y ensayo aislado

## En SmarterASP, a cargo del operador

### PHP efectivo bajo IIS

En **Websites → Manage Website** selecciona el sitio y anota la versión PHP configurada, sin guardar cambios. Para confirmar el runtime web, pide a soporte un extracto de diagnóstico del mismo sitio y pool de IIS/FastCGI con los campos siguientes. Solicita valores efectivos tras aplicar el INI del sitio, sin un volcado completo de PHP. [Ruta del panel de SmarterASP](https://www.smarterasp.net/support/kb/a2407/change-your-websites-version.aspx).

- Patch de PHP, SAPI, arquitectura y TS/NTS. Extensiones `sqlsrv` y su versión, versión de Microsoft ODBC Driver, `mbstring`, `iconv`, `openssl`, `gd`, `zip` y `curl`. `pdo_sqlsrv` es parte del entorno reproducido localmente. La aplicación usa `sqlsrv` para conectar.
- `memory_limit`, `max_execution_time`, timeouts IIS/FastCGI, `open_basedir`, temporal, `session.save_handler`, `session.save_path`, `session.gc_maxlifetime`, `display_errors`, `log_errors` y confirmación de que el log queda fuera del acceso web. No publicar `phpinfo.php`.
- En los logs existentes, pedir código y subestado IIS, fatal PHP y SQLSTATE redactados para los horarios de Susana. Comparar con los límites y con la ruta del PDF. El selector 8.5.x por sí solo acredita únicamente la configuración elegida.

### Cuenta que usa PHP y permisos efectivos

El código anterior usa `manifest.php → Entorno.DBServer=PRO → valk/mu/v1.0/Steins.php → CoreGate.Usuario → valk/mu/v1.0/SqlServer.php → sqlsrv_connect`. El perfil del archivo desplegado, confirmado por el operador, apunta a la base del preflight. Los CSV de permisos corresponden al usuario temporal del portal. Ese usuario es `db_owner`, puede ejecutar los 38 procedimientos legados y tiene lectura e inserción directa en Certificado. Para acreditar el acceso efectivo de PHP, ejecutar las consultas con el login del bloque `PRO` usando un cliente externo autorizado o solicitar evidencia equivalente a soporte. No exportes el archivo ni la clave al chat. En la candidata saneada el campo pasa a `APP_DB_USER`.

Ejecuta estos SELECT **con la identidad de aplicación** en la base confirmada, o pide a soporte que los ejecute con ella y devuelva solo roles y permisos. Un resultado bajo `db_owner` describe la cuenta administrativa. SQL Studio puede ejecutar cada SELECT por separado.

```sql
SELECT DB_NAME() AS base_actual,
       ORIGINAL_LOGIN() AS login_original,
       SUSER_SNAME() AS login_efectivo,
       USER_NAME() AS usuario_bd,
       IS_MEMBER('db_owner') AS es_db_owner;

SELECT s.name AS esquema, p.name AS procedimiento,
       HAS_PERMS_BY_NAME(QUOTENAME(s.name) + '.' + QUOTENAME(p.name),
                         'OBJECT', 'EXECUTE') AS puede_ejecutar
FROM sys.procedures AS p
JOIN sys.schemas AS s ON s.schema_id = p.schema_id
WHERE s.name = N'dbo' AND p.is_ms_shipped = 0
ORDER BY p.name;

SELECT HAS_PERMS_BY_NAME(N'dbo.Certificado', 'OBJECT', 'SELECT') AS lectura_directa,
       HAS_PERMS_BY_NAME(N'dbo.Certificado', 'OBJECT', 'INSERT') AS escritura_directa;
```

Interpretación: `1` concede, `0` deniega y `NULL` exige revisar visibilidad o existencia. La app debe ejecutar los procedimientos requeridos sin depender de `db_owner` ni privilegios directos innecesarios. Los cinco procedimientos nuevos estarán disponibles solo en la copia migrada. Validarlos allí bajo la cuenta de ensayo. Si la cuenta real resulta ser dueña de la base, registrar el hallazgo para definir el usuario de menor privilegio antes de indicar GO.

### Directorio de certificados

- El código construye la carpeta como `Root_Fisica . Root_Out`. En IIS, `Root_Fisica` sale de `APPL_PHYSICAL_PATH`. El código anterior toma `APP_OUTPUT_DIR` y, si falta, usa `out/`. Así, con raíz `D:\sitio\www\`, el valor anterior por defecto es `D:\sitio\www\out\`. Confirma en el panel los valores efectivos antes de concluir cuál utiliza el sitio. [Generación](../../src/gate/omega/xCertificado.php) · [Raíces](../../src/valk/constants.php).
- Por decisión del operador, la candidata conserva `out/` como ruta física por defecto y permite mantener el ajuste existente de `APP_OUTPUT_DIR`. FastCGI requiere escritura, renombrado y lectura. Antes del GO debe confirmarse que IIS dirige las solicitudes de PDF a Valk y que ningún alias sirve los archivos directamente. Se conservan los PDF históricos en su carpeta actual.
- Hoy puedes revisar las raíces y alias en panel o por soporte sin escribir. En el ensayo, coloca un PDF ficticio en la carpeta que vas a validar. Confirma que su ruta física directa no sirve los bytes desde la web, con o sin sesión. Para un PDF ficticio emitido por la candidata, comprueba que la URL de aplicación `/o/<id-opaco>.pdf` devuelve PDF solo a la cuenta autorizada. Verifica HTTP y que el cuerpo carezca de bytes PDF en los rechazos. Evita usar casos clínicos como archivos de prueba. [Ruta de descarga](../../src/valk/alphonse.php).

### Respaldo para el ensayo

Usa un respaldo reciente ya disponible si es apto. Si obtener uno nuevo requiere encolar una operación en el panel, coordínala dentro de la autorización correspondiente. Indica hora de corte y si hay checksum. Descarga por canal cifrado hacia almacenamiento privado, fuera de Git y de cualquier carpeta sincronizada o pública. Guarda SHA-256 y tamaño. Si el ensayo requiere verificar históricos, aplica el mismo criterio a una copia privada de esos PDF. [Respaldo MSSQL en SmarterASP](https://www.smarterasp.net/support/kb/a2372/how-to-create-and-download-a-database-backup.aspx).

## Local, en la instancia aislada autorizada

1. Crear una instancia/volumen exclusivo para el ensayo, sin publicar el puerto SQL ni darle acceso a producción. Montar solo el respaldo autorizado, de solo lectura, en una ruta accesible por SQL Server. Mantener la base y el volumen de referencia fuera de esta instancia. Usar SQL Server 2016 SP3 para equivalencia de motor si está disponible. SQL Server 2019 a nivel 130 sigue siendo ensayo preliminar.
2. En una sesión explícitamente conectada al SQL aislado, ejecutar `RESTORE HEADERONLY`, `RESTORE VERIFYONLY` y `RESTORE FILELISTONLY` sobre el mismo `.bak`. Agregar `WITH CHECKSUM` a `VERIFYONLY` si el respaldo incluye checksums. Anotar posición del backup y todos los nombres lógicos.
3. Elegir nombre único, por ejemplo `alto_tabancura_disposable_rc_YYYYMMDD`. Verificar que `DB_ID` devuelve `NULL`. Usar un `MOVE` por fila de FILELISTONLY con archivos nuevos del volumen aislado. Ejemplo con dos archivos, adaptando nombres y posición:

```sql
IF DB_ID(N'alto_tabancura_disposable_rc_YYYYMMDD') IS NOT NULL
    THROW 50000, 'El destino ya existe. Detener el ensayo.', 1;

RESTORE DATABASE [alto_tabancura_disposable_rc_YYYYMMDD]
FROM DISK = N'/backup/produccion.bak'
WITH FILE = 1,
     MOVE N'<logico_datos>' TO N'/var/opt/mssql/data/alto_rc_YYYYMMDD.mdf',
     MOVE N'<logico_log>' TO N'/var/opt/mssql/data/alto_rc_YYYYMMDD.ldf',
     RECOVERY, STATS = 10;

DBCC CHECKDB (N'alto_tabancura_disposable_rc_YYYYMMDD') WITH NO_INFOMSGS;
```

4. Ejecutar preflight y registrar integridad de históricos antes de cambiar la copia. Crear una identidad local propia y reasociarla si el restore incluye un usuario con SID de origen. Aplicar permisos de ensayo. Ejecutar la migración candidata con manejo de `GO` y parada al primer error, por ejemplo `sqlcmd -S <instancia-aislada> -d <base-desechable> -b -i <migracion.sql>`, con autenticación configurada por canal privado. Repetir el preflight y comprobar marcador y cinco procedimientos.
5. Configurar el artefacto para esa base y un directorio privado de ensayo. Validar emisión, descarga autenticada, denegación a otra cuenta y conservación de históricos. Las suites que crean o eliminan fixtures se ejecutan contra una base sintética separada. Registrar los resultados del ensayo con datos reales como evidencia agregada.

## Instalación futura del artefacto, sujeta a revisión

La candidata carga variables de ejecución y admite un archivo PHP privado `valk-private/config.php` como hermano de la raíz pública cuando FastCGI no permite inyectarlas. El archivo devuelve un arreglo con `APP_DB_HOST`, `APP_DB_NAME`, `APP_DB_USER`, `APP_DB_PASSWORD`, `APP_DB_PORT` cuando corresponda y `APP_OUTPUT_DIR` si se necesita sobrescribir la ruta `out/` por defecto. Los flujos que usan cifrado legado requieren `VALK_OPENSSL_KEY` y `VALK_OPENSSL_IV`. Facebook usa `VALK_FACEBOOK_ID` y `VALK_FACEBOOK_SECRET` si esa integración se habilita. La configuración real queda fuera del ZIP y de Git. Para el ensayo usa valores propios del laboratorio. Confirma con soporte ACL, `open_basedir` y la protección efectiva de `out/` antes de autorizar la instalación.

## Evidencia de la candidata local

ZIP con 333 archivos, sin respaldos, PDF ni configuración privada. La revisión comprobó la ausencia de los valores históricos extraídos de los campos de conexión y claves que se externalizaron. SHA-256 `947e94b56e477240e4d3d6c5c2431dcdfd265ce1138565ce8a506227a5d392c8`. El ZIP proviene del árbol local pendiente de commit.

Pasaron lint de 210 archivos PHP, carga de configuración privada y precedencia de variables de entorno. En Docker con base ficticia pasaron 89 comprobaciones funcionales, 39 de seguridad, 23 de autorización y cuatro generaciones concurrentes. Quedan por verificar el runtime efectivo de SmarterASP y la identidad de aplicación, y por ensayar con respaldo reciente en SQL Server 2016 SP3.

## Evidencia actual del hosting

El panel del sitio `appcertificados` indica PHP 8.5.x. La referencia de soporte a PHP 8.2.35 corresponde a una respuesta de más de un mes de antigüedad. Queda por confirmar el patch efectivo de IIS/FastCGI y que cargue SQLSRV en ese sitio. El operador identifica `/appcertificados/out` como ubicación actual de los certificados. Queda por verificar el alcance desde IIS y el bloqueo de lectura HTTP directa. El archivo local `phpinfo.php` está fuera de la candidata.

## Ensayo del respaldo reciente

El respaldo del 30 de noviembre (63.029.248 bytes) quedó con permisos locales `0600`, excluido de Git. SHA-256 `9cc284e4427252f032068f6216929e9b0c1542359493d59b43e68bff036ef1ca`. En un SQL Server 2019 aislado sin red, pasaron `RESTORE VERIFYONLY`, restauración con archivos nuevos, `DBCC CHECKDB`, preflight y dos aplicaciones consecutivas de la migración. Quedaron registrados el marcador esperado y cinco procedimientos nuevos. Los conteos de usuarios, vacunaciones y certificados se mantuvieron entre la restauración y el final del ensayo. La base de referencia quedó fuera de la prueba y la copia restaurada se eliminó al cerrar el contenedor. Este ensayo no incluye generación de PDF contra la copia real ni ejecución en motor 2016 SP3.

## Corrección del JavaScript de inicio de sesión

La portada publicada incluía el token CSRF y cargaba `/k/jv1.0.js?v=1.0`. El bundle público coincidía con la copia cacheada que no enviaba `X-Valk-CSRF-Token`. El parche reconstruye `cache/jv1.0.js` desde los módulos vigentes y usa `?v=1.1` en la lista cacheada y en su regeneración. La comprobación local del bundle confirmó que la acción de login está disponible y que se envía la cabecera. Queda pendiente verificar el parche en producción. Los resultados SQL adjuntos mostraron cero filas para el marcador y los objetos de Valk 1.1 con visibilidad administrativa.
