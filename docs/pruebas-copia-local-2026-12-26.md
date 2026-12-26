# Copia local para pruebas · avance

## Actualización posterior: laboratorio funcional con límites

Se sustituyó el preparador heredado: los fixtures se identifican mediante la tabla
`ValkTestFixture` y la marca de ejecución, detectan colisiones y no copian historiales.
La copia conserva los datos reales del respaldo; las pruebas se ejecutan en serie.
Se añadieron marcas de contenedor y un recuperador que contrasta manifiesto, marca
SQL y, cuando existe un respaldo temporal, su SHA-256. Si falta la marca, detiene la
eliminación para revisión manual. Se ensayó recuperación con la web detenida.

`./tests/coverage/run.sh` restaura una copia, ejecuta pruebas HTTP, SQL y Chrome,
recoge PCOV y V8, genera HTML bajo `data/inspection/` y retira la copia con su marca.
Dos ejecuciones completas aprobaron: 89 comprobaciones funcionales, 24 de
autorización (incluida tabla PDF de seis alumnos), 39 de seguridad, 87 rechazos de
acciones administrativas, 11 de dosis, 9 de descarga, 3 escenarios de migración y
42 pruebas de navegador, además de bundles y concurrencia de certificados.
Se añadieron cinco comprobaciones de CRUD de alumnos, docentes, sedes y carreras,
incluida una solicitud inválida; se verificaron dos veces en una misma copia y luego
se integraron en dos ejecuciones completas sobre restauraciones independientes.
Una prueba adicional lanzó cuatro lecturas con la misma sesión; se midió también una
actualización SQL sintética con rollback. Los tiempos son locales y orientativos.

PCOV midió inicialmente 1868/2802 líneas (66,7 %) y luego 1901/2802 (67,8 %)
en 72 archivos PHP cargados, excluyendo el escritor XLSX incorporado y `vendor/`;
19 archivos inventariados no se cargaron y no tienen denominador instrumentado.
PCOV no mide ramas. Inicialmente V8 observó 132/192 funciones en dos bundles; tras
incluir tres scripts directos observó 214/280 funciones ejecutadas (76,4 %) en cinco
scripts. Los valores JS no son comparables por el cambio de alcance:
incluye bundles y tres scripts propios directos, sin atribución del bundle a sus
fuentes. No son porcentajes globales. Se conservaron informes HTML con rutas y números
de línea, sin respuestas ni datos de pacientes; la comprobación por patrones conocidos
no sustituye una revisión exhaustiva de privacidad.

La comparación SQL se limita a la igualdad de una consulta por RUT del fixture y diez
mediciones de escritura revertida con y sin índices. En la última ejecución la mediana
fue 131 ms con índices y 216 ms sin ellos, incluyendo el arranque del cliente y conexión;
no demuestra equivalencia general ni detecta regresiones significativas. Cuatro lecturas
simultáneas en una sesión tardaron conjuntamente 178 ms, sin medición comparativa.

Pendiente: una medición global reproducible por archivo propio, cobertura de ramas y
atribución JS de bundles, generación de certificados con registros reales, y cobertura
de CRUD/errores que aún falta.
La recuperación cuando falta la marca SQL requiere revisión manual. El laboratorio queda en
**NO-GO** respecto a los criterios completos de aceptación, pese a que las suites
existentes y la prueba nueva aprobaron.

Los párrafos siguientes registran el avance anterior y no describen el estado actual.

La base de referencia no debe recibir escrituras de las suites. Se restauró una copia
del respaldo local anterior a rendimiento en una base con nombre aleatorio y una web
separada; se instalaron las migraciones 002 y 003 en esa copia. La marca SQL, el
contenedor y el puerto coincidieron en la comprobación del guard y la copia se eliminó
con verificación de marca y manifiesto. El respaldo y la base de referencia no fueron
restaurados ni eliminados. Esta copia corresponde al respaldo elegido, no garantiza
que coincida con el estado actual de producción.

`tests/all.sh`, las suites de integración modificadas, las utilidades de navegador
y `prepare-test-accounts.sh` exigen un identificador de ejecución, base, marca SQL y
web consistentes. Sin ellos el runner falla antes de escribir. El preparador heredado
está bloqueado deliberadamente: selecciona cuentas por nombre o RUT y copia historiales;
una copia desechable no es suficiente para garantizar propiedad de los fixtures.
Los contratos de migración usan ahora nombres aleatorios y solo eliminan una base con
marca coincidente. `create-test-copy.sh` guarda un manifiesto privado; ante fallos
anteriores a la marca, la recuperación exige inspección manual, no borrado por nombre.

Se verificó sintaxis Shell/JavaScript, bloqueo del runner sin identificador,
consistencia de la copia creada y respuesta HTTP 200 de la aplicación original.
No se ejecutó la suite completa tras estos cambios ni dos veces consecutivas. Los
controles aún no cubren todas las formas posibles de ejecutar pruebas individuales;
no se han validado exhaustivamente fallos de restauración ni recuperación tras SIGKILL.
No se midió cobertura, concurrencia de lectura o rendimiento de escrituras. No hay
pruebas nuevas de CRUD ni validación completa de limpieza. No hay commits de este
avance. No considerar la suite lista para proteger un despliegue.
