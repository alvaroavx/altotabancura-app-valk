# Valk 1.1 · Validación productiva previa

**30 de noviembre de 2026 · NO-GO para el ensayo completo con datos reales.** El panel y SQL están en manos del operador. Las capturas de SQL Studio confirman SQL Server 2016 SP3 (13.0.6300.2), compatibilidad 130 y visibilidad de definiciones para la cuenta conectada. El catálogo exportado coincide con el baseline en los campos comparables. Queda pendiente acreditar los permisos de la aplicación, el runtime y el respaldo. El preflight es de solo lectura y el sitio puede seguir en servicio.

## SQL y diferencias pendientes

En SSMS, seleccionar la base indicada en el panel de SmarterASP y configurar un timeout de ejecución de 10 segundos en las opciones del cliente. Activar «Resultados en archivo» solo para el preflight y elegir almacenamiento privado y cifrado, fuera del repositorio.

```sql
SELECT @@SERVERNAME AS servidor,
       DB_NAME() AS base_actual,
       SERVERPROPERTY('ProductVersion') AS version_sql,
       SERVERPROPERTY('ProductLevel') AS nivel_producto,
       HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'VIEW DEFINITION') AS puede_ver_definiciones;
```

Confirmar servidor y base contra el panel y visibilidad igual a `1`. Si el proveedor usa alias, confirmar su equivalencia. Ejecutar [preflight-sql.sql](preflight-sql.sql) sin modificar la conexión ni el texto. Contiene exclusivamente consultas SELECT de catálogo. En SQL Studio, si el lote completo se rechaza, ejecutar un SELECT por vez y conservar cada resultado en la ubicación privada. Si una consulta individual se rechaza, conservar su etiqueta y el identificador del error. Usar la cuenta de administrador confirmada exclusivamente para ese lote. Sus permisos describen esa identidad. Para acreditar permisos efectivos de la aplicación, el operador debe aportar la salida del bloque de permisos bajo esa identidad o evidencia del proveedor.

| Dimensión | Referencia local | Producción |
|---|---|---|
| Motor y compatibilidad | SQL Server 2019 15.0.4500.2, nivel 130. Mínimo exigido para la release SQL Server 2016 SP3 y nivel 130. | 13.0.6300.2 SP3, nivel 130 |
| Objetos legados | 10 tablas, 38 procedimientos, 4 funciones SQL y 13 índices con nombre en el manifiesto. | Coinciden por nombre y tipo. Coinciden los 79 objetos del inventario, incluidos los constraints. |
| Forma y definiciones | Columnas, claves, FKs, índices, parámetros, dependencias y hashes de módulos. | Coinciden 46 columnas, 11 filas de claves, 12 filas de FK, 24 filas de índices, 93 parámetros o retornos, 101 dependencias por objeto y 42 hashes de módulos junto con ANSI_NULLS y QUOTED_IDENTIFIER. |
| Cuenta y marcador | App de laboratorio con `EXECUTE` de base y sin lectura directa de documentos. Marcador Valk 1.1 posterior a la migración. | La sesión de inspección tiene `db_owner`, visibilidad de definiciones y `sysadmin=0`. Base `READ_WRITE`. Marcador ausente y objetos Valk 1.1 ausentes, como se esperaba antes de migrar. Faltan los dos resultados del bloque de permisos y evidencia bajo la identidad de aplicación. |

Se compararon los diez CSV con los manifiestos. Se quitó el espacio de relleno del tipo de módulo, se homologaron los indicadores de confianza y habilitación de FK y se compararon dependencias por nombre de objeto. El manifiesto guarda IDs internos y la consulta productiva devuelve el nombre de columna referenciada, por lo que esa columna no se incluyó en la comparación. En los índices se compararon los campos compartidos por ambos inventarios y se comprobó que ninguno viene deshabilitado. También coinciden compatibilidad, collation, modelo de recuperación y opciones de snapshot. La exportación registra `AUTO_CLOSE=0`, `AUTO_SHRINK=0` y `PAGE_VERIFY=CHECKSUM`. Revisar campos adicionales mediante los [manifiestos versionados](../../database/baseline/manifest/). Resolver diferencias de nombres generados, firmas y hashes con revisión privada de la definición pertinente. Si hay un objeto requerido ausente, un tipo incompatible, metadatos insuficientes, permisos no acreditados o un marcador parcial, detener la preparación y registrar la diferencia. SQL Server 2016 SP3 sigue sin ensayo directo.

## SmarterASP e intermitencia

Abrir **Websites → Manage Website** en modo de inspección. Registrar PHP seleccionado y pedir evidencia del PHP efectivo bajo IIS/FastCGI, con arquitectura/TS-NTS, versiones de `sqlsrv`, ODBC y extensiones. Consultar al operador del hosting por límites PHP/FastCGI y configuración efectiva de sesión si el panel solo indica la versión seleccionada. [Panel SmarterASP](https://www.smarterasp.net/support/kb/a2407/change-your-websites-version.aspx).

- **PDF.** Verificar ruta privada efectiva, ausencia de alias IIS público, permisos de la identidad FastCGI sobre salida y temporales, cuota y espacio libre. La prueba de escritura y renombrado queda en el ensayo aislado.
- **Sesiones.** Confirmar almacenamiento, tiempo de expiración, HTTPS y atributos de cookie por configuración o evidencia existente, sin guardar valores de cookies.
- **Incidente.** Aún faltan las horas con zona y logs correspondientes. Correlacionar ruta redactada, código y subestado IIS, duración, fatal PHP y SQLSTATE. Driver o timeout, ACL/cuota, consulta lenta y pérdida de sesión siguen como hipótesis. Conservar solo evidencia redactada. [Opciones del panel y logs IIS](https://www.smarterasp.net/support/kb/c165/control-panel-v10.aspx).

## Respaldo y restauración

Con autorización posterior, obtener un respaldo completo reciente de SQL Server por el panel o del proveedor, con hora de corte y evidencia de checksum disponible. Coordinar la copia del PHP vigente, su configuración privada y los PDF existentes requeridos para recuperar el corte previo. Registrar versiones, rutas lógicas y permisos. Usar transferencia cifrada y almacenamiento de acceso restringido fuera del repositorio. El respaldo de SQL puede obtenerse desde **Databases → Backup**. Si se empaquetan archivos desde **Files**, la salida del panel debe quedar en un directorio privado. [Respaldo SQL](https://www.smarterasp.net/support/kb/a2372/how-to-create-and-download-a-database-backup.aspx) · [Respaldo de archivos](https://www.smarterasp.net/support/kb/a2371/how-to-back-up-website-files.aspx).

Verificar tamaño y SHA-256 tras la transferencia. En instancia aislada y autorizada, ejecutar `RESTORE VERIFYONLY`, revisar `FILELISTONLY`, restaurar con `MOVE` a archivos nuevos y pasar `DBCC CHECKDB`. Usar un nombre único, comprobar equivalencia de permisos y preservar evidencia agregada de posesión e integridad. El ensayo con copia real y su comprobación de integridad siguen pendientes.

## Configuración sensible y artefacto PHP

| Archivo | Tratamiento previsto |
|---|---|
| `src/valk/mu/v1.0/Steins.php` | Retirar parámetros de conexión embebidos. Cargar la conexión desde configuración de ejecución privada y fallar ante parámetros incompletos. |
| `src/valk/default/dKeys.php`, `src/valk/keys.php` | Retirar valores criptográficos embebidos. Confirmar consumidor activo y compatibilidad de los flujos que dependen del cifrado antes de rotar. |
| `src/gate/keys.php`, `src/manifest.php`, `src/gate/var.php`, `src/.user.ini` | Revisar valores de integración, URLs y ajustes dependientes del sitio. Versionar solo plantillas o valores públicos aprobados. |
| `src/valk/mu/v1.0/Mail.php` | Revisar direcciones operativas embebidas antes de distribuir el artefacto. |

Para el ensayo, consultar si el plan SmarterASP permite inyectar configuración a FastCGI. Si no, usar un archivo privado fuera de la raíz web y legible por la identidad del sitio, verificando `open_basedir` y permisos. La aplicación debe cargarlo con un contrato explícito. Ensayar primero en IIS aislado. La bandera `APP_ENV=local` cambia el comportamiento de la aplicación y es propia del laboratorio.

En la ventana autorizada, reprovisionar secretos de servicio de SQL y criptografía con el operador. Ensayar la nueva identidad SQL y sus permisos, activar la nueva configuración y revocar la anterior una vez comprobado el servicio. Tratar el cambio criptográfico como dependiente de los flujos que lo consumen. Las contraseñas derivadas del RUT conservan su contrato.

Se preparó un ZIP PHP de ensayo desde el árbol local, con configuración de conexión y claves fuera del archivo. Queda pendiente identificar el commit de liberación y validar la integración IIS del paquete antes de aprobarlo. Inspeccionar su contenido extraído con inventario y detección de secretos de salida redactada. Excluir `.env`, backups, PDFs clínicos, logs, temporales y configuración privada. Registrar SHA-256 del archivo, comprobar arranque con configuración privada de ensayo y verificar que en IIS esa configuración y los PDF históricos queden fuera de acceso directo. Ver pasos manuales y ensayo en [SmarterASP](ensayo-smarterasp.md).

## Pruebas locales y decisión

- SQL antes del ajuste devolvió un documento `Ready` sin alumnos vinculados y la regresión falló con `51214`. Con la corrección, el mismo caso exige resultado vacío y el caso positivo conserva la descarga de un documento asociado.
- Después del ajuste pasaron 3 escenarios de migración sobre respaldo sintético, 89 comprobaciones funcionales, 39 de seguridad, 23 de autorización y cuatro generaciones concurrentes en PHP 8.5.12 y sqlsrv 5.13.3. SHA-256 de la migración candidata local: `5785a6a93871a5550d1bde88cecefa52303a6015fcaa3768efe9f8360bb19386`.
- La clínica requiere certificados nuevos. Rigen emisión y descarga autenticada, ámbito propio de alumnos, universidad para docentes y alcance aprobado para administradores. Los históricos se conservan protegidos. La recuperación de URLs históricas queda fuera de la liberación.
- Pasar a ensayo completo cuando estén confirmados el preflight, la compatibilidad de IIS/SQL, el entorno aislado autorizado, el respaldo reciente y un paquete PHP revisado. Producción sigue en operación y exclusivamente en modo de inspección para esta tarea.

## Emisión sin escritura en `out/` (1 de diciembre de 2026)

En producción, todas las emisiones posteriores al despliegue quedaron `Failed` y `out/` permaneció vacía. El hosting no concede a PHP escritura en `out/` ni en `log/`, y el cambio de ACL depende de soporte de SmarterASP. Para no depender de ese permiso, la emisión ya no exige persistir el PDF:

- `xCertificado.php` construye el PDF en memoria (`ConstruirCertificadoDocumento`). Intenta guardarlo en `out/` y, si no puede, continúa. Registra en la sesión del emisor los alumnos del documento y completa el documento en SQL (`Ready`).
- `alphonse.php`, en `/o/<id>.pdf`, mantiene la autorización por `spValk11_CertificadoDescargar`. Sirve el archivo si existe y, si no, reconstruye el PDF en memoria solo para el mismo actor y tipo de documento registrados en su sesión. Sin esa entrada responde 404.
- `gatekeeper.php` registra con `error_log` la excepción de cualquier acción y agrega el detalle técnico a la respuesta 500 solo para el perfil administrador.

No hay cambios de SQL, configuración ni JavaScript. Limitación: si el PDF no quedó en disco, el enlace sirve únicamente en la sesión que lo generó; para otra descarga se emite de nuevo.

Validación en laboratorio con PHP 8.5.12: con salida escribible y con la carpeta de salida en modo `555` pasaron 89 comprobaciones funcionales, 23 de autorización, 39 de seguridad y la prueba de concurrencia. En modo sin escritura no se creó ningún archivo.

### Certificados sin copia en disco (8 de diciembre de 2026)

Por decisión del responsable del proyecto, los certificados emitidos ya no se guardan: no hay motivo para conservar copias. `xCertificado.php` dejó de intentar escribir en `out/` (se eliminó `PersistirCertificadoDocumento`), y `alphonse.php` ya no busca el archivo en disco: toda descarga reconstruye el PDF en memoria para la sesión emisora. La emisión todavía construye el PDF una vez para validarlo antes de marcar el documento `Ready`. El contrato SQL no cambia: `PhysicalName` sigue siendo obligatorio y único, y se llena con un nombre aleatorio que nunca se escribe. `out/` queda solo para exportaciones XLSX.

El mismo día se verificó en producción que PHP escribe en `log/php_errors.log`: una excepción provocada de forma controlada con una acción de solo lectura quedó registrada. En `out/` quedaban 92 PDF del 3 de diciembre, generados por la versión que todavía intentaba guardarlos.

### Corrección de defectos de la interfaz (8 de diciembre de 2026)

Defectos detectados en la auditoría de UX y verificados en el código. No agregan ni quitan funciones:

| # | Defecto | Corrección |
|---|---|---|
| 1 | Una dosis recién agregada no marcaba como editados su número ni su fecha, y esos cambios no se guardaban | `AddVaccine` (`xVacuna.php`) agrega `onchange="$.UpdateVaccine(this)"` igual que las filas existentes |
| 2 | Editar una vacuna sin lote guardaba el texto "Sin lote" como lote | El campo de edición queda vacío. `SaveVacuna` acepta lote vacío solo si la vacuna ya lo tenía vacío (`data-original`); una nueva lo sigue exigiendo |
| 3 | En la vista del alumno, desde la cuarta dosis la etiqueta repetía la anterior, y la columna Observación no tenía encabezado | Etiqueta calculada por fila (`Nª dosis` desde la cuarta) y encabezado `Observación` |
| 4 | "Modificar un Docente" abría el formulario de alta | Con el panel sin cargar, `focus` resalta la tabla de docentes; "Agregar un Docente" usa la acción `new` |
| 5 | `$.IsAdminUp()` buscaba `#adminrow`, que es una clase, y cada atajo recargaba los cinco paneles | Detecta el panel por `#resultsrow #docentesrow` |
| 6 | "Eliminar filtros" del administrador no volvía a buscar y vaciaba todas las fechas de la página | Vuelve a buscar si había resultados y no hay una ficha de alumno abierta (la búsqueda reemplaza `#resultsrow` y la cerraría). Limpia solo las fechas de la barra lateral |
| 7 | Los errores HTTP solo llegaban a la consola y los 500 no se capturaban | `$.ValkNotice` muestra un aviso accesible (`role="alert"`) para todo estado ≥ 400 salvo 401, que conserva el regreso a la portada. Para 500 usa el texto del servidor |
| 8 | `LoadPaginacion` con tamaño de página 0 o no numérico producía `DivisionByZeroError` | `TamanoPaginaValido` acepta solo los tamaños de la interfaz (10, 20, 50, 100, 200, 500) y vuelve a 10 en otro caso, en `LoadPaginacion` y en `LoadResultadosPaginado` |

Además, `jx1.0.js` y `ja1.0.js` se servían sin parámetro de versión y con caché de un año. `valk/scripts.php` agrega ahora `?v=<fecha del archivo>`, y `jv1.0.js` sube a `?v=1.2`. Los bundles de `cache/` se regeneraron desde las fuentes, con el mismo minimizador de Valk; la versión anterior de `jx1.0.js` se reproduce byte a byte desde HEAD.

Validación en el laboratorio: pasaron 89 comprobaciones funcionales, 23 de autorización, 39 de seguridad y la de concurrencia.

**Revisión de arquitectura y pruebas versionadas.** Una revisión independiente encontró que las suites existentes no cubrían ninguno de estos arreglos y detectó una regresión en el 6: con una ficha abierta, "Eliminar filtros" la cerraba y se perdían los cambios sin guardar. Se corrigió, se restringieron los tamaños de página y se versionaron pruebas nuevas (ver [`tests/README.md`](../../tests/README.md)): `bundles.sh`, `certificate-download.sh`, `admin-vaccines.sh` y una suite de navegador con Playwright (`tests/browser/`). Cada prueba nueva se validó revirtiendo el arreglo que protege y comprobando que fallara. El checklist posterior al despliegue está en [`smoke-produccion.md`](smoke-produccion.md).
