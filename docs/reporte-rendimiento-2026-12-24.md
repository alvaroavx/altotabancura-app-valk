# Reporte de rendimiento · 24 de diciembre de 2026

Mejora del tiempo de respuesta sin cambiar datos, y corrección de tres errores de la búsqueda. La base local ya tiene las migraciones 002 y 003. **Producción no está actualizada.**

## Resultado

| Desde el clic hasta ver los datos | Antes | Después | Mejora |
|---|---:|---:|---:|
| Entrar como administrador (panel completo) | 25,7 s | 497 ms | 52× |
| Ver todos los alumnos | 7,9 s | 634 ms | 13× |
| Buscar "gonzalez" | 7,0 s | 633 ms | 11× |
| Buscar un RUT | 6,4 s | 367 ms | 17× |
| Abrir ficha de alumno | 284 ms | 284 ms | similar |

Medido en Chrome con el código original y el nuevo ejecutándose en el mismo equipo, uno a continuación del otro. Es una corrida por caso. La base es el respaldo de producción del 1 de diciembre: 105.535 usuarios y 273.245 dosis.

Los tiempos de producción serán distintos, porque el servidor y la red son otros. La proporción debería ser parecida; hay que medirla después de publicar.

## Qué causaba la demora

1. **Listado de sedes.** Por cada una de las 388 sedes se volvía a contar a todos los usuarios de cada universidad y se escribía la lista completa de universidades. Eran 5,5 MB de HTML y unos 21 s. Ahora se consulta y se escribe una vez.
2. **Peticiones en fila.** El panel hace varias peticiones a la vez, pero la sesión de PHP las atendía de a una: todo esperaba a las sedes. Ahora las lecturas liberan la sesión.
3. **Búsqueda de alumnos.** Para cada alumno se quitaban las tildes de nombre, apellido y RUT antes de comparar. Ahora se traduce la palabra buscada a un patrón y se compara directo. Sin texto, se omite la comparación.
4. **RUT e ingreso.** Se aplicaba una función a cada fila de la tabla. Ahora usan índice.
5. **Una conexión por consulta.** Ahora se reutiliza la misma durante cada petición.

## Qué se cambió

**Base de datos**, en `database/migrations/002_rendimiento_consultas.sql`:

- Seis índices: tres en `Usuario` y tres en `UsuarioVacuna`. Ocupan unos 30 MB.
- Seis procedimientos con la misma firma y las mismas columnas: `spSel_Usuario_Paginado`, `spSel_Usuario_Total`, `spSel_Usuario`, `spSel_Usuario_Rut`, `spRec_Usuario_Autentificar` y `spSel_Sede`.
- Una función auxiliar, `Fn_PatronBusqueda`.

**Aplicación:**

- `valk/mu/v1.0/SqlServer.php`: conexión reutilizada.
- `valk/gatekeeper.php`: libera la sesión en lecturas y comprime la respuesta.
- `valk/alphonse.php`, `valk/tools/tValk.php`: compresión de JS y CSS, y respuesta 304 cuando el navegador ya tiene el archivo.
- `gate/class/cUniversidad.php`, `cVacuna.php`: no repiten la misma consulta dentro de una petición.
- `gate/omega/xSede.php`, `xUniversidad.php`, `xUsuario.php`, `gate/js/jxAdmin.js` y `cache/jx1.0.js`: lista de universidades una vez por tabla y ficha sin consulta duplicada.

Las consultas del administrador para universidades, carreras y vacunas conservan su procedimiento: reescribirlas no daba ventaja. `spSel_Sede` del administrador tarda lo mismo o hasta unos 15 ms más por ejecución; lo compensa ejecutarse sin las 388 consultas repetidas.

## Cómo se comprobó

La equivalencia de resultados corresponde a la migración 002; la 003 cambia la búsqueda a propósito.

- **Mismos resultados.** En 24 búsquedas se comparó la lista completa del procedimiento original con la del nuevo: mismos alumnos, valores, repeticiones y total. También el orden, salvo al ordenar por fecha de nacimiento, donde solo se comparó el conjunto. Otras 35 comparaciones cubren catálogos, RUT, ingreso y la búsqueda antigua. Sin diferencias.
- **Datos intactos.** Conteo y huella idénticos en siete tablas antes de instalar, después de instalar dos veces y después de revertir.
- **Reversa.** `002_rendimiento_consultas_reversa.sql` recupera el esquema original.
- **Suite de la aplicación.** Todas las suites del laboratorio aprobadas, incluidas 37 pruebas en Chrome. Cuatro son nuevas: edición de sedes, páginas completas, paginador y búsqueda por varias palabras. Cuatro pruebas anteriores se ajustaron porque buscaban los botones de alta donde estaban antes del commit `30f3930`.

Dos diferencias deliberadas: los empates de orden ahora se resuelven por `IdUsuario`, de modo que las páginas no varían entre cargas, y el carácter `[` se busca como texto en vez de actuar como comodín.

**Sin comprobar:** IIS y SQL Server 2016. El laboratorio usa Apache y SQL Server 2019 con compatibilidad 130.

## Cómo publicarlo

Seguir [`publicacion-rendimiento.md`](publicacion-rendimiento.md): respaldo, orden, verificación y reversa.

## Errores corregidos

Están en `database/migrations/003_correccion_busqueda.sql` y en el paginador de la aplicación. Cambian lo que ve el usuario:

1. **La paginación omitía alumnos.** Con páginas de 10 se veían 9 y el décimo no aparecía en ninguna. Ahora cada página trae todas sus filas.
2. **Alumnos repetidos y resultados de más.** "juan perez" traía a quienes tenían cualquiera de las dos palabras (2.707 alumnos, algunos dos veces). Ahora exige todas y muestra a cada uno una vez: 20 alumnos. Cada palabra puede estar en el nombre, el apellido o el RUT.
3. **Miles de botones de página.** El administrador recibía unos 10.500 botones (0,8 MB). Ahora ve la primera página, las cercanas y la última, y un campo "Ir a" para cualquier otra (menos de 1 KB).

Además, una búsqueda nueva del administrador parte en la página 1. Antes conservaba la página anterior y podía mostrarse vacía.

Se comprobó contra el procedimiento original: en 6 búsquedas el resultado coincide con la intersección de buscar cada palabra por separado, sin repetidos y con el total correcto.

## Ideas para más adelante

- Mostrar primero la coincidencia exacta de RUT.
- Mostrar los alumnos vistos o editados recientemente al entrar.
- Registrar en el servidor las consultas que superen un segundo, para detectar demoras en producción.
- Exportar a Excel el resultado filtrado.

## Detalle por petición

Mediana de 3 corridas del servidor, sin contar el dibujo en pantalla. Las búsquedas suman tabla y paginación.

| Petición o grupo de peticiones | Antes | Después | Mejora |
|---|---:|---:|---:|
| Admin: abrir panel completo (6 peticiones simultaneas) | 21,0 s | 258 ms | 81× |
| Admin: LoadSidebar | 127 ms | 158 ms | similar |
| Admin: LoadDocenteAdmin | 7 ms | 10 ms | similar |
| Admin: LoadUniversidadAdmin | 69 ms | 71 ms | similar |
| Admin: LoadSedeAdmin | 22,0 s | 122 ms | 180× |
| Admin: LoadCarreraAdmin | 49 ms | 55 ms | similar |
| Admin: LoadVacunaAdmin | 95 ms | 80 ms | similar |
| Admin: buscar sin filtros (tabla + paginacion) | 9,1 s | 90 ms | 101× |
| Admin: buscar "gonzalez" | 10,5 s | 613 ms | 17× |
| Admin: buscar "juan perez" | 21,9 s | 1,0 s | 22× |
| Admin: buscar RUT | 10,4 s | 358 ms | 29× |
| Admin: filtrar universidad | 2,5 s | 64 ms | 39× |
| Admin: filtrar por fecha | 7,9 s | 235 ms | 34× |
| Admin: abrir ficha alumno (3 vacunas) | 473 ms | 146 ms | 3× |
| Admin: abrir ficha por RUT | 3,8 s | 153 ms | 25× |
| Admin: formulario nuevo alumno | 127 ms | 91 ms | similar |
| Admin: formulario nueva sede | 98 ms | 63 ms | similar |
| Docente: cargar filtros | 193 ms | 44 ms | 4× |
| Docente: guia (sede sugerida) | 928 ms | 23 ms | 41× |
| Docente: buscar sin filtros | 1,6 s | 66 ms | 24× |
| Docente: buscar "gonzalez" | 1,6 s | 540 ms | 3× |
| Alumno: ver mi certificado | 12 ms | 10 ms | similar |
| Alumno: generar certificado | 41 ms | 19 ms | 2× |
| Login alumno | 34 ms | 9 ms | 4× |

## Detalle por procedimiento

Medido con la migración 002; con la 003 los tiempos son similares. Mediana de 5 corridas. "Antes" y "después" se midieron en momentos distintos, con el equipo compartido; las diferencias de pocos milisegundos no son significativas.

| Procedimiento y caso | Antes | Después | Mejora | Lecturas antes | Lecturas después |
|---|---:|---:|---:|---:|---:|
| Paginado: sin filtros | 3,2 s | 16 ms | 199× | 2.114.415 | 445 |
| Total: sin filtros | 2,2 s | 70 ms | 32× | 1.767.201 | 711 |
| Paginado: una palabra (gonzalez) | 3,1 s | 343 ms | 9× | 1.782.610 | 2.879 |
| Total: una palabra (gonzalez) | 3,0 s | 430 ms | 7× | 1.767.201 | 1.863 |
| Paginado: dos palabras (juan perez) | 4,8 s | 508 ms | 9× | 1.776.977 | 4.140 |
| Total: dos palabras (juan perez) | 4,8 s | 456 ms | 10× | 1.767.322 | 3.139 |
| Paginado: tres palabras | 6,9 s | 676 ms | 10× | 1.797.804 | 5.412 |
| Total: tres palabras | 6,9 s | 698 ms | 10× | 1.771.589 | 4.385 |
| Paginado: RUT 8 digitos | 2,9 s | 151 ms | 19× | 1.767.633 | 1.418 |
| Total: RUT 8 digitos | 2,9 s | 135 ms | 22× | 1.767.201 | 1.226 |
| Paginado: sin resultados | 3,0 s | 208 ms | 14× | 1.767.625 | 1.369 |
| Total: sin resultados | 3,0 s | 196 ms | 15× | 1.767.201 | 1.219 |
| Paginado: solo universidad | 878 ms | 12 ms | 72× | 527.441 | 876 |
| Total: solo universidad | 612 ms | 28 ms | 21× | 440.691 | 354 |
| Paginado: solo sede | 274 ms | 16 ms | 17× | 169.613 | 409 |
| Total: solo sede | 195 ms | 12 ms | 16× | 141.654 | 233 |
| Paginado: solo carrera | 556 ms | 12 ms | 46× | 335.068 | 392 |
| Total: solo carrera | 384 ms | 24 ms | 16× | 279.889 | 549 |
| Paginado: fecha desde | 2,8 s | 45 ms | 61× | 1.785.589 | 13.690 |
| Total: fecha desde | 2,0 s | 167 ms | 12× | 1.584.871 | 1.165 |
| Paginado: rango fecha 2018 | 335 ms | 74 ms | 5× | 235.549 | 13.117 |
| Total: rango fecha 2018 | 261 ms | 82 ms | 3× | 208.765 | 743 |
| Paginado: universidad+texto+fecha | 1,3 s | 369 ms | 4× | 1.015.407 | 7.855 |
| Total: universidad+texto+fecha | 1,2 s | 429 ms | 3× | 1.013.937 | 5.989 |
| Paginado: docente sin filtros | 813 ms | 29 ms | 28× | 527.440 | 876 |
| Total: docente sin filtros | 551 ms | 57 ms | 10× | 440.690 | 354 |
| Paginado: pagina 5000 | 3,3 s | 307 ms | 11× | 2.114.831 | 2.103 |
| Paginado: 500 por pagina | 3,3 s | 41 ms | 81× | 2.114.407 | 10.278 |
| Paginado: orden universidad | 3,4 s | 225 ms | 15× | 2.114.435 | 749 |
| Usuario_Rut | 1,9 s | < 1 ms | — | 1.488 | 12 |
| Login | 20 ms | < 1 ms | — | 431 | 10 |
| Usuario (busqueda antigua) | 3,9 s | 466 ms | 8× | 2.866.971 | 68.298 |
| Editar vacuna (UsuarioVacuna) | 86 ms | < 1 ms | — | 1.015 | 19 |
| Eliminar vacuna inexistente | 86 ms | < 1 ms | — | 998 | 3 |
| Universidad (docente) | 20 ms | 9 ms | 2× | 1.490 | 117 |
| Sede (docente) | 41 ms | 8 ms | 5× | 8.908 | 125 |
| Carrera (docente) | 33 ms | 39 ms | similar | 1.679 | 313 |
