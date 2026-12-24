# Rendimiento de la búsqueda de alumnos

Medición y prioridades para las mejoras SQL de la búsqueda de alumnos (MEJ-13, MEJ-20 en [`09-mejoras-deuda-tecnica.md`](09-mejoras-deuda-tecnica.md)). Se midió en el laboratorio el 2026-12-08. Es el diagnóstico previo: los cambios y su resultado están en [`reporte-rendimiento-2026-12-24.md`](reporte-rendimiento-2026-12-24.md).

Es una mejora acotada, fuera de lo comprometido con el cliente. No debe cambiar lo que hace la aplicación: mismos resultados, mismo orden y los mismos filtros.

## Cómo funciona hoy

Cada búsqueda de administrador o docente hace dos llamadas al servidor:

| Acción Valk | Procedimiento | Devuelve |
|---|---|---|
| `LoadResultadosPaginado` | `spSel_Usuario_Paginado` | La página de alumnos |
| `LoadPaginacion` | `spSel_Usuario_Total` | El total, para la paginación |

Los dos procedimientos repiten la misma consulta. El texto buscado se divide en palabras (`STRING_SPLIT`). Luego, para cada usuario:

- normaliza tildes de nombres y apellidos con `REPLACE` anidados y los compara con `LIKE '%palabra%'`;
- recorre `Usuario` de nuevo para hacer lo mismo con el RUT, sin puntos ni guion.

Tienen dos ramas casi idénticas, con filtro de fecha y sin él. El paginado además cuenta las dosis de cada alumno con una subconsulta.

## Medición

Laboratorio Docker local con la copia restaurada: 105.535 usuarios y 273.245 dosis. Es la duración de cada procedimiento invocado con `sqlcmd` dentro del contenedor, como administrador y con página de 10. Se hicieron dos corridas, con diferencias menores a 0,3 s. El costo fijo de una consulta trivial fue de 0,13 s.

| Búsqueda | Paginado | Total | Suma |
|---|---:|---:|---:|
| Sin texto ni filtros | 3,3 s | 2,2 s | **5,5 s** |
| Una palabra (apellido común) | 3,0 s | 2,9 s | **5,9 s** |
| Dos palabras | 4,9 s | no medido | — |
| RUT de 8 dígitos | 2,9 s | no medido | — |
| Solo universidad | 0,9 s | 0,7 s | 1,6 s |
| Solo fecha de vacuna desde | 1,3 s | 1,0 s | 2,3 s |

En producción "Ver alumnos" sin filtros tarda entre 6 y 15 segundos (MEJ-20). Es coherente con estas cifras más la red y la carga del servidor compartido.

Índices existentes en las tablas de la búsqueda:

| Tabla | Índice | Columnas |
|---|---|---|
| `Usuario` | `PK_Usuario` (clustered) | `IdUsuario` |
| `Usuario` | `IX_Usuario` | `Username` |
| `Usuario` | `IX-Usuario-TipoUsuario` | `IdUsuario`, `Nombres`, `Apellidos`, `Username`, `Password`, `IdSede`, `Rut`, `IdCarrera`, `FechaNacimiento`, `IdEstado`, `IdTipoUsuario` |
| `UsuarioVacuna` | `IX_UsuarioVacuna` | `IdUsuario` |
| `Sede` | `PK_Sede` (clustered) | `IdSede` |

`IX-Usuario-TipoUsuario` empieza por `IdUsuario`, así que solo sirve como copia reducida de la tabla. No sirve para filtrar por tipo, estado ni sede.

## Prioridades

Ordenadas por impacto estimado. Los puntos 1 y 2 son la propuesta para la mejora acotada.

### 1. Filtro de texto (impacto alto, esfuerzo bajo a medio)

Es lo que más pesa: sin texto o con una palabra se gastan cerca de 3 s por procedimiento.

- **Búsqueda vacía.** `STRING_SPLIT('')` deja una palabra vacía y `LIKE '%%'` coincide con todos. La búsqueda sin filtros paga así el recorrido completo con normalización. Basta con omitir las uniones de texto cuando no hay palabras. Se espera que baje a cerca de lo medido en "solo universidad" (0,7 a 0,9 s).
- **Normalización precalculada.** Agregar columnas calculadas y persistidas con nombre completo y RUT normalizados. El `LIKE` compara entonces una columna ya lista y se eliminan los `REPLACE` por fila.
- **Un solo recorrido.** Las coincidencias de nombre y RUT se pueden calcular en una pasada.
- **RUT.** Si el texto parece RUT (solo dígitos, eventualmente con K), buscar por igualdad o prefijo para usar un índice. Cambia resultados cuando hoy se encuentra un RUT por un fragmento intermedio, así que requiere decisión.

Riesgo de comportamiento: cuando un alumno coincide con varias palabras, hoy la unión puede repetirlo y el peso depende de esa repetición. Antes de cambiar, hay que fijar los resultados actuales con pruebas de regresión: mismos alumnos, mismo orden y mismo total para un conjunto de búsquedas.

### 2. Una sola consulta por búsqueda (impacto alto, esfuerzo medio)

El total repite todo el trabajo del paginado. Si se devuelve con `COUNT(*) OVER()` en la misma consulta, el servidor trabaja una vez por búsqueda. Ahorra entre 2 y 3 s por búsqueda en los casos lentos.

Requiere que `LoadPaginacion` reciba el total sin volver a consultar. Las dos acciones de Valk se mantienen, por ejemplo guardando el total en la sesión o devolviéndolo junto con el HTML de resultados. No cambia el contrato de la interfaz.

### 3. Índices (impacto medio, esfuerzo bajo)

- `Usuario (IdTipoUsuario, IdEstado, IdSede)` con las columnas de la grilla incluidas, para filtros por universidad, sede o carrera.
- `UsuarioVacuna` por fecha de vacunación, con `IdUsuario`, para el filtro de fecha.

Conviene después de 1 y 2, porque mientras dominen los `LIKE` con comodín inicial el plan seguirá recorriendo la tabla.

### 4. Conexión por consulta (impacto medio en todas las peticiones, esfuerzo medio)

`SqlServer.php` abre una conexión por consulta. En el laboratorio cuesta poco, pero se paga en todas las peticiones. Pesa más si en producción la base está en otro servidor. No se midió en producción.

### 5. Caché de catálogos y carga de controladores (impacto bajo)

Ver MEJ-13. Mejora el tiempo de cada pantalla, no el de la búsqueda.

### Fuera del alcance acotado

"Exigir al menos un filtro" o mostrar solo registros recientes (MEJ-20) también acelera, pero cambia el comportamiento. Requiere decisión del cliente.

## Condiciones para aplicar cambios

- Los procedimientos versionados están en `database/baseline/procedures/`. Cada cambio va como migración, con respaldo previo de producción y plan de reversa (ver [`valk-1.1/liberacion-productiva.md`](valk-1.1/liberacion-productiva.md)).
- Medir antes y después en el laboratorio con el mismo método y las mismas búsquedas de esta tabla.
- Pruebas de equivalencia: para un conjunto fijo de búsquedas (vacía, una palabra, dos palabras, RUT con y sin formato, con tildes, cada filtro y fecha), comparar ids, orden y total entre el procedimiento actual y el nuevo.
- Mantener `tests/all.sh --browser` en verde.
