# Pruebas

Todas corren en el [laboratorio Docker](../docs/09-entorno-local.md), en una **copia desechable** de la base. Los scripts comprueban que la base, el contenedor web y el identificador coincidan, y se niegan a escribir en otra parte.

## Preparar una copia

Necesita un respaldo `.bak` en `data/`: usa el de `BACKUP_FILE` en `.env`, u otro indicado con `VALK_TEST_BACKUP=<archivo>.bak`. La copia contiene sus datos reales y se le aplican las migraciones.

```bash
./scripts/create-test-copy.sh > /tmp/copia.txt
eval "$(grep '^export' /tmp/copia.txt)"
./scripts/prepare-test-accounts.sh          # cuentas y dosis ficticias
```

Usa el puerto 18082. Para una segunda copia en paralelo: `VALK_TEST_PORT=18083`.

## Ejecutar

```bash
./tests/all.sh                              # HTTP, SQL y paquetes
./tests/all.sh --browser                    # además, navegador
(cd tests/browser && npx playwright test specs/07-admin-fase3.spec.mjs)   # una sola
./tests/coverage/run.sh                     # crea su copia, mide cobertura y la elimina
```

Las pruebas que comparten una copia van **en serie**. Para acelerar, repartirlas entre dos copias.

La primera vez, instalar Playwright con `cd tests/browser && PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm ci`. Usa el Chrome del sistema.

## Eliminar la copia

```bash
./scripts/remove-test-copy.sh "$VALK_TEST_RUN_ID" "--confirm=$VALK_TEST_RUN_ID"
```

Si la creación se interrumpió, usar `recover-test-copy.sh` con los mismos argumentos. Cada copia deja un manifiesto en `data/inspection/`. Nunca eliminar bases o contenedores por prefijo.

## Suites

| Archivo | Qué comprueba |
|---|---|
| `bundles.sh` | Los paquetes de JavaScript coinciden con sus fuentes |
| `run.sh` | Ingreso, vista de cada perfil, emisión y contenido del PDF |
| `certificate-authorization.sh` | Quién puede emitir y descargar cada certificado |
| `certificate-download.sh` | Descarga por sesión, otro alumno, cierre de sesión y tope de 20 documentos |
| `certificate-concurrency.sh` | Emisiones simultáneas |
| `security-contracts.sh` | Registro de acciones, CSRF, sesión, rutas y errores |
| `dispatcher-admin-denials.sh` | Rechazo de acciones de administración a los demás perfiles |
| `admin-crud.sh` | Alta, edición y baja de alumnos, docentes, sedes y carreras |
| `admin-vaccines.sh` | Dosis, vacunas sin lote y tamaños de página |
| `sql-migration.sh` | Instalación y repetición de la migración 001 sobre una restauración propia |
| `state-a-smoke.sh` | Ingreso y ficha del alumno |
| `benchmark-local.sh` | Tiempos del listado. No forma parte de `all.sh` |
| `php85-compat.php`, `session-contract.php` | Compatibilidad con PHP 8.5 y contrato de sesión. Se ejecutan aparte |

### Navegador (`browser/specs`)

| Pruebas | Tema |
|---|---|
| 01, 03, 10 | Ingreso, avisos de error y bloqueo durante la carga |
| 05, 06 | Descargas y vista del docente |
| 02, 07, 14, 15, 20 | Secciones, teclado, tamaños, títulos y consistencia de administración |
| 08, 09, 11, 12, 13 | Carga de catálogos, búsqueda, filtros, orden y paginador |
| 04, 16, 17, 18, 19 | Dosis, modales, salida con cambios, ficha y eliminación en uso |
| 21 | Recorrido guiado |

Fallan ante cualquier excepción de JavaScript, `console.error` o respuesta de error que la prueba no espere.

## Límites

- IIS y SQL Server 2016 no se reproducen aquí: se revisan al [publicar](../docs/10-publicacion.md).
- No se prueba la emisión de cientos de certificados ni el uso con lector de pantalla.
- Registro y recuperación de contraseña no se prueban porque no están en uso.
- La cobertura mide solo los archivos cargados y no mide ramas. Su informe queda en `data/inspection/`.

No guardar en Git ni en informes respuestas, capturas o trazas: la copia contiene datos reales.
