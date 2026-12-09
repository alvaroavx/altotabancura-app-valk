# Pruebas del laboratorio

Todas corren contra el laboratorio Docker local (ver [`docs/entorno-local.md`](../docs/entorno-local.md)), nunca contra producción. Comparten una base de datos, así que se ejecutan en serie. `scripts/prepare-test-accounts.sh` restablece los fixtures (alumnos `99999991` a `99999996`, docentes `docente.prueba@local.test` y `docente.b.prueba@local.test`).

```bash
APP_BASE_URL=http://127.0.0.1:18081/ ./tests/all.sh            # suites HTTP y bundles
APP_BASE_URL=http://127.0.0.1:18081/ ./tests/all.sh --browser  # además, navegador
```

El puerto `18080` de `.env` puede estar ocupado por otro proyecto. En ese caso, levantar el laboratorio con `APP_HTTP_PORT=18081 APP_BASE_URL=http://127.0.0.1:18081/ docker compose up -d` y usar el mismo `APP_BASE_URL` en las pruebas.

| Suite | Qué cubre |
|---|---|
| `bundles.sh` | Los bundles de `src/cache` coinciden con sus fuentes (`scripts/build-bundles.php`), son JS válido, y la portada los pide con versión |
| `run.sh` | Flujos funcionales por perfil: login, vista del alumno, emisión y contenido del PDF, listado del docente |
| `certificate-authorization.sh` | Autorización horizontal de emisión y descarga (AC-01 a AC-23) |
| `security-contracts.sh` | Dispatcher, CSRF, sesión, rutas internas y errores |
| `certificate-concurrency.sh` | Emisiones concurrentes |
| `certificate-download.sh` | Descarga sin copia en disco: misma sesión, otra pestaña, otro alumno, sin sesión, tope de 20 documentos, logout y nueva sesión |
| `admin-vaccines.sh` | Dosis de un alumno (alta provisional, edición, etiqueta `Nª dosis`), vacuna sin lote y tamaños de página inválidos |
| `browser/` | Playwright Test con el Chrome del sistema: login de los tres perfiles, atajos de administración, "Eliminar filtros" (con y sin ficha abierta), avisos de error (404, 500, 502 con HTML, abort, 401, 400), dosis desde la ficha, catálogo de vacunas, descargas del alumno y del docente, umbral del formato tabla y tamaño de página |
| `sql-migration.sh`, `state-a-smoke.sh`, `php85-compat.php`, `session-contract.php` | Migración SQL de Valk 1.1, estado previo, compatibilidad PHP 8.5 y contrato de sesión |

Las pruebas de navegador fallan ante cualquier excepción JS, `console.error` o respuesta HTTP de error que el escenario no declare como esperada. Para instalarlas: `cd tests/browser && PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm ci`. No descargan navegadores: usan `google-chrome`.

**Al cambiar JS de `gate/js` o `valk/js`:** ejecutar `php scripts/build-bundles.php` y versionar `src/cache`. `bundles.sh` falla si se olvida.

**Cobertura (2026-12-08):** no se mide cobertura de líneas; el laboratorio no tiene `pcov` ni `xdebug`. De las 61 acciones de `src/gate/actions.php`, las pruebas nombran 25 (alrededor de 40 %); las de navegador ejercitan otras de forma indirecta (cabecera, barra lateral, paneles). Sin pruebas: alta, edición y eliminación de sedes, carreras, universidades y usuarios (`CreateModify*`, `Remove*`), registro y recuperación de contraseña (`Registrar`, `RecoverPass*`) y los selects encadenados (`LoadSelect*`).

**Límites conocidos:**
- Los fixtures tienen 5 alumnos, así que el formato tabla (más de 5) solo se prueba como umbral en el navegador; la emisión en tabla la cubre `certificate-authorization.sh`.
- No hay pruebas de volumen de la emisión múltiple (100 a 500 alumnos).
- Los catálogos Sede, Carrera y Docente solo tienen cobertura parcial.
