# Consolidación técnica · 26 de diciembre de 2026

## Estado y límites

**NO-GO para preparar publicación como resultado de esta consolidación:** faltan
limpieza verificable, cobertura de rutas críticas y comprobaciones del entorno de
destino. No se accedió a producción. Álvaro autorizó posteriormente el uso de la base
restaurada real en el laboratorio; sus datos no deben aparecer en informes ni Git.

La suite se inició contra el laboratorio existente y se interrumpió al comprobar
que `scripts/prepare-test-accounts.sh` copia dosis y observaciones de usuarios
preexistentes a identidades de prueba. La base proviene de un respaldo restaurado;
esos historiales pueden contener datos reales. La ejecución parcial aprobó
10 comprobaciones de bundles, 89 funcionales, 23 de autorización, 39 de seguridad,
concurrencia de cuatro emisiones, 9 de descarga, 10 de vacunas y 7 de navegador antes
de detenerse. Posteriormente el usuario autorizó usar esa base local. Se eliminaron
los logs temporales de la ejecución interrumpida.

No existe medición inicial ni final de cobertura de líneas: no se instrumentó PHP
o JavaScript, ni se pueden inferir porcentajes de cobertura a partir de los conteos
de pruebas. La ejecución previa de 42 casos de navegador también usó el preparador
existente y tiene la misma procedencia de datos.

Tras la autorización se ejecutó `APP_BASE_URL=http://127.0.0.1:18081/ ./tests/all.sh
--browser` completo: aprobaron 10 comprobaciones de bundles, 89 funcionales, 23 de
autorización, 39 de seguridad, 87 rechazos administrativos en 29 acciones, una prueba
de cuatro emisiones concurrentes, 9 de descarga, 11 de dosis y 42 casos de Chrome.
La primera ejecución posterior a la autorización terminó con error del ejecutor al
editar su lista mientras corría, pese a pasar sus pruebas; se repitió íntegra con la
lista fija y terminó con código 0. Los logs temporales con posibles datos se eliminaron.

## Matriz inicial por módulo

| Módulo y riesgo | Perfil y operación | Evidencia actual | Brechas |
|---|---|---|---|
| Dispatcher y sesión, alto | Anónimo, alumno, docente, admin | `security-contracts.sh`: integración HTTP de login, CSRF, perfiles y rutas; `dispatcher-admin-denials.sh`: 87 rechazos de 29 acciones administrativas | No cubre todas las acciones autenticadas por rol ni todos los parámetros; sesión expirada real pendiente |
| Certificados, alto | Tres perfiles, generar y descargar | `run.sh`, `certificate-authorization.sh`, `certificate-download.sh`, `certificate-concurrency.sh`: integración HTTP/SQL/PDF; Playwright: E2E de descargas | Seis alumnos en tabla, caracteres especiales y fallo de almacenamiento no están demostrados; el fallo de generación está simulado |
| Búsqueda y SQL, alto | Docente y admin | Playwright `09-busqueda.spec.mjs` ejercita paginación y varias palabras; autorización prueba universidad | Matriz exhaustiva de filtros, empates y equivalencia reproducible pendiente; evidencia histórica en reporte de rendimiento |
| Dosis y vacunas, alto | Admin | `admin-vaccines.sh` comprueba persistencia SQL; `04-vaccines.spec.mjs` ejercita UI | Falta verificar cancelación e interrupciones, condiciones inválidas y limpieza completa |
| Usuarios y catálogos, alto | Admin | `run.sh` y `07-admin-fase3.spec.mjs` crean, editan y eliminan universidad; hay pruebas parciales de vacunas | CRUD y negativos de alumnos, docentes, sedes y carreras incompletos |
| Interfaz y accesibilidad, medio | Tres perfiles | Playwright prueba navegación, respuestas, descargas, móvil y escritorio | Hay pruebas solo de presencia/HTTP; lector de pantalla y revisión visual completa pendientes |
| Runtime y bundles, medio | Aplicación | `bundles.sh`, `php85-compat.php`, `session-contract.php`: contratos y compatibilidad | No miden cobertura ni sustituyen pruebas E2E |

`tests/all.sh --browser` no incluye automáticamente `sql-migration.sh` ni todos los
scripts de contrato aislados. Las suites comparten base y se serializan con un lock;
no son independientes. `certificate-authorization.sh` y `certificate-concurrency.sh`
no limpian todos los documentos SQL generados; algunos otros scripts capturan errores
de limpieza y pueden dejar residuos. También hay borrados por nombre y un ID fijo de
documento de prueba: deben sustituirse por identificadores propios y limpieza acotada.
No se verificó limpieza completa tras la interrupción.

El commit `3d9dda7` cambió cuatro selectores/aserciones para la nueva ubicación de
botones; mantuvo comprobaciones de acceso o presencia. La aserción de seguridad cambió
el texto esperado en `LoadAdmin`, por lo que ya no verifica el botón desde esa misma
respuesta; `run.sh` comprueba su presencia en el dashboard. No se demuestra con esto
que toda la interacción o autorización quede cubierta.

## Hallazgos

1. **Alto — procedencia de fixtures y privacidad.** Reproducción estática:
   `scripts/prepare-test-accounts.sh` selecciona usuarios existentes y copia su
   `UsuarioVacuna` a cuentas de prueba. Puede incluir fecha y observación reales.
   Su uso local fue autorizado. Propuesta: limitar divulgación, proteger las cuentas
   reservadas ante colisión y evitar guardar salidas con datos clínicos.
2. **Medio/alto — residuos e independencia.** Las pruebas de certificados crean
   registros SQL y algunas no tienen limpieza asociada. Usar identificadores únicos,
   registrar IDs propios y limpiar en `trap`, incluso al fallar; verificar estado previo
   y posterior y no borrar por patrones amplios.
3. **Medio — dosis provisional inmediata.** `$.AddVaccine` llama a `UserVaccine`
   antes de guardar la ficha; `spIns_UsuarioVacuna` inserta una fila con vacuna
   `SIN INFORMACIÓN` y fecha actual. Una interrupción puede dejarla persistida. La
   suite de dosis ya ejercía la inserción; se añadió una aserción de caracterización
   de la fila y la fecha, aprobada en laboratorio. No se modificó
   el comportamiento. Propuesta: acordar si debe diferirse la escritura o limpiarse
   al cancelar, con pruebas de interrupción y un plan para registros existentes.
4. **Medio — preparación de usuarios.** El preparador actual actualiza una cuenta
   administrativa por nombre y copia datos de usuarios existentes. No asumir que un
   identificador coincide con un fixture sin comprobar propiedad y alcance.

## Rendimiento y preparación

El [reporte histórico](reporte-rendimiento-2026-12-24.md) informa una corrida de
Chrome por caso y medianas de 3 peticiones o 5 ejecuciones de procedimiento según
la sección; no documenta percentiles ni dispersión suficiente para inferirlos.
Compara el mismo respaldo en el mismo equipo, pero algunas mediciones se hicieron
en momentos distintos. Evitar proyectar la proporción de mejora a producción.

Medición actual reproducible con `./tests/benchmark-local.sh`: 2 solicitudes de
calentamiento y 10 mediciones secuenciales por caso, con el mismo conjunto local.
Para `LoadResultadosPaginado` sin filtros: mediana 72 ms, p95 75 ms, rango 71–75 ms;
para búsqueda del fixture por identificador: mediana 204 ms, p95 216 ms, rango
196–216 ms. El tiempo incluye generación de payload y arranque de procesos locales;
no incluye pintar la página ni `LoadPaginacion`. Con diez muestras, p95 es el máximo
observado y no es una estimación robusta. No es una comparación antes/después.

La migración 002 crea seis índices sobre `Usuario` y `UsuarioVacuna`: aceleran
lecturas, pero añaden mantenimiento a escrituras y ocupan espacio. El costo de
escritura y concurrencia sostenida no se midió aquí. La 003 modifica deliberadamente
la semántica de búsqueda y paginación. `gatekeeper.php` libera la sesión para
ciertas lecturas; la prueba de cuatro emisiones no mide el bloqueo de lecturas con
una misma sesión. SQL Server 2016 e IIS productivos permanecen sin comprobar.

Antes de publicar: respaldar y verificar, comparar procedimientos efectivos y
permisos, ensayar compatibilidad y reversa con una copia autorizada, fijar umbrales
con el responsable, medir al menos mediana y p95 por ruta en varias corridas y bajo
concurrencia controlada, y vigilar errores, bloqueos y escrituras. Revertir ante
resultados incorrectos, errores persistentes o regresiones sostenidas que superen los
umbrales acordados. No se ejecutaron migraciones productivas.

## Riesgos de seguridad por verificar

| Tema | Evidencia y acción |
|---|---|
| HTTPS | La documentación histórica informa HTTP; verificar TLS y redirección efectivos en hosting antes de transmitir datos. |
| Secretos | Existe configuración externa en código; verificar valores efectivos, exposición e historial y coordinar rotación con el operador. No registrar secretos. |
| SQL | Permisos de la identidad de aplicación productiva no verificados; comprobar mínimo privilegio. |
| Document root, logs y almacenamiento | El router local y `web.config` se versionan, pero no prueban ACL ni acceso directo en IIS; revisar logs, PDFs históricos, directorios y permisos con operador. |
| Estado | Valk 1.1 y optimizaciones: evidencia de laboratorio; estado efectivo de producción y migraciones 002/003 no confirmado. Controles pendientes o decisiones postergadas no se consideran resueltos. |

## Cobertura instrumentada

PHP no muestra `pcov` ni Xdebug en el PHP local consultado; verificar también el
runtime web antes de decidir. PCOV o Xdebug podrían evaluarse solo en laboratorio;
la cobertura de navegador puede estudiarse con la instrumentación V8 de Chrome ya
disponible, sin incorporar un framework. Ninguna herramienta se instaló ni se validó
en esta revisión. Medir primero una línea base en laboratorio y acotar el
denominador a código propio ejecutable; el 80 % es una referencia, no una garantía.
