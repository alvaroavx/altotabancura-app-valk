# Valk · Fase 3 Administrador

La administración tiene un menú de un nivel con seis secciones: **Alumnos** y **Docentes** (Personas), y **Universidades**, **Sedes**, **Carreras** y **Vacunas** (Catálogos). Cada una muestra un solo panel existente de Valk, sin acciones ni consultas nuevas. Se navega con botones de sección (`aria-current`) y el título de la página cambia con la sección. Desde cada panel se agrega con «Nuevo» o «Nueva» y se modifica con «Editar» en la fila.

El menú inicia visible y el botón del encabezado lo oculta para ampliar las tablas. Hasta 57 rem es una fila de pestañas con icono y texto. Hasta 43 rem muestra solo iconos, y el texto queda como nombre accesible. Escape lo cierra y devuelve el foco al botón.

Los atajos administrativos se retiraron en diciembre de 2026 porque repetían estas acciones ([D-16](../decisiones/README.md)). `#contenido_admin` se conserva vacío porque `$.CleanFilters` lo usa para reconocer al administrador. `$.SidebarFocus`, `$.SidebarNew`, `$.AddAlumno`, `$.EditAlumno` y `$.AddDocente` siguen en `jxAdmin.js`, sin uso desde la interfaz.

Los formularios agrupan cada campo con su etiqueta visible en una grilla que pasa a una columna en móvil. Las acciones quedan separadas por jerarquía:

- **Guardar** es la acción principal.
- **Cancelar**, **Editar Vacunas** y **PDF** son secundarias.
- **Eliminar** se marca como destructiva.

Toda eliminación iniciada desde la interfaz abre un diálogo de confirmación. El foco queda en Cancelar, Escape cierra sin enviar nada y, al cancelar, el foco vuelve al botón de origen. En escritorio se mantienen las tablas. En móvil cada fila se muestra como ficha con la etiqueta de cada dato. Mientras hay solicitudes en curso, la zona de estado informa carga, éxito o error (`role="status"`, `aria-busy`).

## Capturas de la fase 3 original

| Sección | Móvil · 360 px | Escritorio · 1280 px |
|---|---|---|
| Alumnos, con ficha abierta | [admin-alumnos-360](evidencia/admin-alumnos-360.png) | [admin-alumnos-1280](evidencia/admin-alumnos-1280.png) |
| Docentes, con ficha del docente ficticio | [admin-docentes-360](evidencia/admin-docentes-360.png) | [admin-docentes-1280](evidencia/admin-docentes-1280.png) |
| Catálogos, filtrados por «VALK QA» | [admin-catalogos-360](evidencia/admin-catalogos-360.png) | [admin-catalogos-1280](evidencia/admin-catalogos-1280.png) |

Las capturas se generan con `VALK_ADMIN_EVIDENCE=<carpeta> npx playwright test specs/07-admin-fase3.spec.mjs -g renderiza` y usan solo fixtures ficticios.

## Ajuste visual de diciembre de 2026

Se reescribió `alto-tabancura-admin.css` para dar al panel un aspecto administrativo y compacto. Solo cambia la presentación.

- **Densidad:** controles de 36 px y filas de 40 px en escritorio. En táctil o hasta 43 rem, controles de 44 px y campos con texto de 16 px.
- **Texto:** 14 px en peso 400 para datos y campos, 500 en etiquetas y botones, 600 solo en títulos y encabezados.
- **Color:** menú azul marino, datos en gris oscuro, azul lleno para la acción principal y rojo solo para eliminar registros.
- **Encabezado:** comparte el azul marino del menú lateral, sin línea divisoria. El botón que abre y cierra el menú muestra solo el icono, a la izquierda del logo, y conserva su nombre accesible.
- **Tablas:** sin franjas ni pie duplicado, acciones en una línea y cifras a la derecha. Entre 43 y 72 rem la tabla de alumnos se compacta y, si no cabe, se desplaza dentro de su marco.
- **Filtros:** desde 43 rem usan todo el ancho, con búsqueda, filtros adicionales y botones en una fila y las cuatro listas en columnas. En móvil siguen apilados. Las listas largas tienen 240 px de alto y desplazamiento propio. Sedes, Carreras y Fecha vuelven a desplegarse: `.hidden` con `!important` anulaba a `ToggleFiltro`.
- **Alcance de selectores:** la vista docente también usa el id `docentes`. Las reglas del panel deben empezar con `#docentes.at-admin`, nunca con `#docentes`.

Las capturas de la tabla anterior son anteriores a este ajuste.

## Contratos y alcance

- No cambian SQL, persistencia, autenticación, permisos, reglas de negocio ni la generación o descarga de certificados.
- Las acciones de Valk, sus campos AJAX y los `onclick` heredados se conservan. `alto-tabancura-admin.js` decora el DOM que entrega el servidor y no reemplaza manejadores.
- Los controles heredados con forma de `div` reciben `role="button"`, `tabindex` y nombre accesible. Enter y Espacio los activan.
- La confirmación intercepta los `onclick` de `DeleteUsuario`, `DeleteDocente`, `DeleteUniversidad`, `DeleteSede`, `DeleteCarrera`, `DeleteVacuna` y `RemoveVaccine`. Al confirmar, se ejecuta el mismo manejador original. La aplicación no tenía confirmaciones nativas, así que no hay doble diálogo.
- No se agregan dependencias. Se usan CSS Grid y Flexbox con `<dialog>` nativo.
- "Nuevo Docente" se movió de la barra general a la sección Docentes.

## Archivos de esta fase

- `src/gate/omega/xAdmin.php`
- `src/gate/omega/xDashboard.php`, barra lateral del administrador
- `src/index.php`, carga de `alto-tabancura-admin.css` y `.js`
- `src/gate/css/alto-tabancura-admin.css`
- `src/gate/js/alto-tabancura-admin.js`
- `tests/browser/specs/01-login.spec.mjs`, ingreso del administrador
- `tests/browser/specs/07-admin-fase3.spec.mjs`
- `docs/decisiones/README.md` (D-15)
- `docs/ux-fase-3/README.md` y `docs/ux-fase-3/evidencia/`

Ajustes de cierre de esta entrega:

- Cancelar y PDF heredaban el rojo lleno de `.adminbtn.cancel` y se veían como acciones destructivas.
- La columna de acciones de la tabla de alumnos se comprimía hasta partir "Editar" letra por letra, y los encabezados y datos se cortaban a mitad de palabra.
- La prueba de capturas filtraba Carreras y Sedes con ids de tabla inexistentes.
- Se ajustaron cuatro pruebas existentes que dependían del marcado anterior a las fases 1 a 3. Ahora verifican el contenido, no el HTML exacto: `run.sh`, `security-contracts.sh`, `admin-vaccines.sh` y B-06 en `04-vaccines.spec.mjs`, que ahora abre la sección Catálogos.

## Regresión local

Laboratorio en `http://127.0.0.1:18081/` con el árbol de trabajo de las fases 1 a 3, ejecutado con `./tests/all.sh --browser`.

| Comprobación | Resultado |
|---|---|
| Suites HTTP y bundles | Bundles 10, funcionales 89, autorización 23, seguridad 39, concurrencia, descarga 9 y vacunas 10: todas aprobadas |
| Navegador | 31 pruebas aprobadas, incluidas las cuatro de Fase 3 |
| Teclado | Recorrido de secciones con Tab, activación con Enter y Espacio; editar un alumno lleva el foco al primer campo y Cancelar lo devuelve a «Editar» sin perder la búsqueda |
| Catálogo con escritura | Alta, edición y eliminación de una universidad ficticia. Escape en la confirmación no envía `RemoveUniversidad`, y Eliminar la envía una vez |
| Dosis | Agregar una dosis al alumno ficticio llama `UserVaccine` una vez. Retirarla pide confirmación y llama `DetachVaccine` una vez |
| Presentación | 320, 360 y 1280 px sin desbordamiento horizontal en las tres secciones |

## Pendientes para el cierre visual

De esta fase:

- Falta la revisión con lector de pantalla.

Registrados en la revisión de la Fase 2 (D-15):

1. Compactar la barra de selección y descarga del docente en móvil, sobre todo sin alumnos seleccionados.
2. Hacer más evidente la descarga individual por alumno, reutilizando solo el flujo y los permisos existentes.
3. Probar una emisión real en formato tabla con seis o más alumnos ficticios. Hoy los fixtures tienen cinco alumnos: hace falta agregar fixtures, no cambiar el código.

## Defectos preexistentes observados

No se corrigieron en esta fase:

- "Agregar otra Vacuna" guarda de inmediato una dosis "SIN INFORMACIÓN" (`UserVaccine`). Si el administrador abandona la ficha, la dosis queda en el certificado.
- La búsqueda sin filtros tarda varios segundos. Ver [`../rendimiento-busquedas.md`](../rendimiento-busquedas.md).
