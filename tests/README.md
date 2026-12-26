# Pruebas del laboratorio

**Laboratorio desechable:** no ejecutar pruebas de escritura contra la base de referencia.
`tests/all.sh` y el preparador exigen una copia con identificador, marca SQL y web
coincidentes. El preparador crea fixtures propios sin copiar historiales; detiene la
operación ante colisiones. La copia restaura el respaldo configurado y conserva sus datos.

Para ejecutar la suite instrumentada en una copia nueva: `./tests/coverage/run.sh`.
Construye la imagen local de PCOV si falta, ejecuta las suites, genera un informe en
`data/inspection/` y elimina la copia identificada. Se necesita Docker, Chrome y las
dependencias Playwright instaladas. El informe PHP cubre solo archivos cargados;
el de JavaScript mide funciones V8 observadas, no líneas globales de las fuentes.
No copia respuestas ni datos de pacientes al informe.

`scripts/create-test-copy.sh` crea una copia y un manifiesto privado. Para una
interrupción, `scripts/recover-test-copy.sh <id> --confirm=<id>` verifica propiedad;
si la marca no existe o no coincide, se detiene para revisión manual. Nunca eliminar
por prefijo. `scripts/remove-test-copy.sh <id> --confirm=<id>` retira una copia con
marca y manifiesto coincidentes. Detalles y limitaciones: [copia local](../docs/pruebas-copia-local-2026-12-26.md).

Todas corren contra el laboratorio Docker local (ver [`docs/entorno-local.md`](../docs/entorno-local.md)), nunca contra producción. Comparten una copia de base y se ejecutan en serie. Las cuentas administrativas de prueba y sus dosis son sintéticas; las consultas de listado también recorren la información real de la copia. No incluir datos clínicos, credenciales ni salidas sin depurar en informes o Git.

```bash
./tests/coverage/run.sh  # copia desechable, suites HTTP, navegador y cobertura
```

Para ejecutar `tests/all.sh` directamente, cree primero una copia con `scripts/create-test-copy.sh` y use las variables que imprime; el guard comprueba el puerto y la marca. Para cambiar el puerto de prueba use `VALK_TEST_PORT`, sin editar `.env`. `scripts/smoke-test.sh` comprueba la instancia local habitual.

| Suite | Qué cubre |
|---|---|
| `bundles.sh` | Los bundles de `src/cache` coinciden con sus fuentes (`scripts/build-bundles.php`), son JS válido, y la portada los pide con versión |
| `run.sh` | Flujos funcionales por perfil: login, vista del alumno, emisión y contenido del PDF, listado del docente |
| `certificate-authorization.sh` | Autorización horizontal de emisión y descarga (AC-01 a AC-23) |
| `security-contracts.sh` | Dispatcher, CSRF, sesión, rutas internas y errores |
| `dispatcher-admin-denials.sh` | Rechazo de acciones administrativas para anónimo, alumno y docente |
| `certificate-concurrency.sh` | Emisiones concurrentes |
| `certificate-download.sh` | Descarga sin copia en disco: misma sesión, otra pestaña, otro alumno, sin sesión, tope de 20 documentos, logout y nueva sesión |
| `admin-vaccines.sh` | Dosis de un alumno (alta provisional, edición, etiqueta `Nª dosis`), vacuna sin lote y tamaños de página inválidos |
| `admin-crud.sh` | Alta, edición y baja lógica de alumnos, docentes, sedes y carreras; rechazo de eliminación sin parámetro |
| `browser/` | Playwright Test con el Chrome del sistema: login de los tres perfiles, atajos de administración, "Eliminar filtros" (con y sin ficha abierta), avisos de error (404, 500, 502 con HTML, abort, 401, 400), dosis desde la ficha, catálogo de vacunas, descargas del alumno y del docente, umbral del formato tabla y tamaño de página |
| `sql-migration.sh`, `state-a-smoke.sh`, `php85-compat.php`, `session-contract.php` | Migración SQL de Valk 1.1, estado previo, compatibilidad PHP 8.5 y contrato de sesión |

Las pruebas de navegador fallan ante cualquier excepción JS, `console.error` o respuesta HTTP de error que el escenario no declare como esperada. Para instalarlas: `cd tests/browser && PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm ci`. No descargan navegadores: usan `google-chrome`.

**Al cambiar JS de `gate/js` o `valk/js`:** ejecutar `php scripts/build-bundles.php` y versionar `src/cache`. `bundles.sh` falla si se olvida.

**Cobertura medida en laboratorio (26 de diciembre de 2026):** la imagen de pruebas
usa PCOV para peticiones PHP reales. La medición inicial fue de **1868/2802 líneas
(66,7 %)** y la final de **1901/2802 (67,8 %)** en 72 archivos cargados, excluyendo
`vendor/` y el escritor XLSX incorporado. Otros 19 archivos inventariados no se
cargaron y no tienen denominador instrumentado; por tanto, no son porcentajes globales.
PCOV no mide ramas.

V8 observó inicialmente **132/192 funciones** en dos bundles y, en la medición final,
**214/280 (76,4 %)** en cinco scripts. Los valores no son comparables porque cambió el
alcance; la medición final no atribuye los bundles a sus fuentes ni incluye archivos
no cargados. El informe HTML lista archivos PHP observados y líneas no ejecutadas.
El cierre de la ampliación y sus límites aceptados están en [copia local](../docs/pruebas-copia-local-2026-12-26.md).

Las pruebas de CRUD y seguridad cubren escenarios relevantes, pero no todas las
condiciones de error. Registro, recuperación de contraseña y selects encadenados
mantienen cobertura parcial o pendiente. La validación del hosting productivo es
independiente de los resultados del laboratorio.

**Límites conocidos:**
- El umbral del formato tabla se comprueba en navegador y `certificate-authorization.sh` genera y descarga un PDF real con seis alumnos de la universidad docente.
- No hay pruebas de volumen de la emisión múltiple (100 a 500 alumnos).
- Los catálogos Sede, Carrera y Docente solo tienen cobertura parcial.
