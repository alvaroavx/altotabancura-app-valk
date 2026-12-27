# 07 · Interfaz

Aspecto administrativo, sobrio y compacto, igual en los tres perfiles. Los estilos usan Grid y Flexbox, sin Bootstrap, y cada archivo se limita a su vista: `.at-access`, `.at-student`, `.at-teacher` o `.at-admin`.

| Archivo (`gate/css` y `gate/js`) | Alcance |
|---|---|
| `alto-tabancura` | Variables, encabezado, ingreso, alumno, carga y «Volver arriba» |
| `alto-tabancura-docente` | Docente |
| `alto-tabancura-admin` | Administrador |
| `alto-tabancura-admin-tour.js` | Recorrido guiado |

## Base visual

- Tipografías Inter y Heebo, servidas desde `res/alto-tabancura/`. Logo institucional original.
- Colores en variables `--at-*` de `alto-tabancura.css`. No escribir colores sueltos si ya existe la variable.

| Variable | Uso |
|---|---|
| `--at-action` | Acción principal y foco |
| `--at-dark` | Acción principal al pasar el mouse |
| `--at-ink`, `--at-muted` | Texto y texto secundario |
| `--at-bg`, `--at-wash`, `--at-line`, `--at-control` | Fondos y bordes |
| `--at-danger` | Error y eliminación |

## Reglas

- **Guardar** es la acción principal; **Cancelar** y **PDF** son secundarias; **Eliminar** va en rojo.
- Crear y editar siempre ocurre en un modal, nunca en la fila.
- Una acción no disponible se muestra inactiva con el motivo, no se esconde.
- Todo botón del portal de administración tiene un `title` que explica qué hace.
- Los mismos nombres en menú, tablas, formularios y mensajes.
- Mientras hay una solicitud en curso, «Cargando…» cubre la pantalla y no admite otra acción.
- Los errores aparecen en un aviso que se puede cerrar.
- Todo funciona con teclado: foco visible, Escape cierra y el foco vuelve al botón de origen.
- Se respeta `prefers-reduced-motion`.

## Administración según el ancho

| Ancho | Comportamiento |
|---|---|
| Más de 57 rem | Menú lateral fijo, que se contrae a iconos. Ayuda al pie y «Volver arriba» encima |
| Hasta 57 rem | El menú pasa a una fila de pestañas. Sin recorrido guiado |
| Hasta 43 rem | Menú solo con iconos y cada fila de tabla se muestra como ficha |

## Cómo se une con Valk

El servidor entrega el HTML de Valk y `alto-tabancura-admin.js` lo adapta: etiquetas, `title`, modales, pestañas y confirmaciones. Las operaciones siguen siendo las de `jx*.js`. Por eso:

- Los selectores dependen de los `id`, clases y `onclick` del HTML de Valk. Al cambiarlos, revisar ese archivo, el recorrido y las pruebas de navegador.
- Los catálogos traen los campos de edición ocultos en cada fila (`.rework`); el modal los copia y los devuelve al guardar.
- `#contenido_admin` está vacío a propósito: `$.CleanFilters` lo usa para reconocer al administrador.
