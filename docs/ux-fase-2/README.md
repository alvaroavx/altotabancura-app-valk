# Valk · Fase 2 Docente

La búsqueda y los filtros se presentan juntos. **Buscar** o **Enter** aplica el borrador. Editar o restablecer controles no consulta alumnos. Una búsqueda satisfactoria usa los contratos vigentes de lista y total, una llamada de cada tipo. La navegación conserva los valores aplicados aunque el formulario tenga un nuevo borrador.

En escritorio se mantiene la tabla. En móvil, cada registro se presenta como ficha compacta con los mismos datos y selección. **Seleccionar esta página** opera dentro del listado mostrado. Al marcar alumnos aparecen el conteo y las acciones junto a resultados. Una fila seleccionada usa la descarga individual existente. Dos o más usan el consolidado y el formato tabla queda disponible desde seis. El área de resultados informa estados inicial, carga, error y vacío.

## Capturas

| Ancho | Antes | Fase 2 |
|---|---|---|
| 360 px | [Listado anterior](../ux-fase-0/evidencia/actual-docente-360.png) | [Listado actualizado](evidencia/docente-360.png) |
| 1280 px | [Listado anterior](../ux-fase-0/evidencia/actual-docente-1280.png) | [Listado actualizado](evidencia/docente-1280.png) |

## Contratos y alcance

Se conservan las acciones de Valk y sus campos AJAX. La autorización se mantiene en el servidor. El formulario docente muestra solamente las sedes y carreras de la universidad asignada. Los controles son independientes hasta aplicar la combinación con Buscar. Los filtros, listados y navegación no introducen nuevas consultas SQL. El flujo administrativo conserva sus vistas y listeners.

El 26 de diciembre de 2026 se revisaron capturas actuales del alumno en escritorio y móvil, compartidas por Álvaro, quien considera que la vista se ve bien. Se conserva el diseño actual; no se acordaron cambios para aprovechar más el ancho de escritorio ni para ajustar la escala tipográfica. La captura muestra el contenido y su distribución, pero no permite comprobar el foco inicial. En una eventual publicación se debe comprobar WOFF2 en IIS con la ruta de Valk y la alternativa de tipografía de sistema de la Fase 1. La revisión con lector de pantalla sigue pendiente.

## Archivos de esta fase

- `src/index.php`
- `src/gate/omega/xCore.php`
- `src/gate/omega/xDashboard.php`
- `src/gate/omega/xUsuario.php`
- `src/gate/css/alto-tabancura-docente.css`
- `src/gate/js/alto-tabancura.js`
- `src/gate/js/alto-tabancura-docente.js`
- `tests/browser/specs/01-login.spec.mjs`
- `tests/browser/specs/02-admin.spec.mjs`, solo la prueba docente
- `tests/browser/specs/05-downloads.spec.mjs`, búsqueda del docente acotada a RUT ficticios
- `tests/browser/specs/06-docente.spec.mjs`
- `docs/decisiones/README.md`
- `docs/ux-fase-2/README.md`
- `docs/ux-fase-2/evidencia/docente-360.png`
- `docs/ux-fase-2/evidencia/docente-1280.png`

## Regresión local

**Ocho casos de Playwright aprobados** con las cuentas ficticias existentes del laboratorio en 18081 y la preparación de cuentas deshabilitada.

| Comprobación | Resultado |
|---|---|
| Ingreso docente y búsqueda | Sin consulta inicial. Al editar o restablecer filtros no se solicita el listado. Buscar dispara una solicitud de resultados, una de total y cero de barra superior. |
| Universidad y selección | La búsqueda del fixture de otra universidad devuelve vacío. Seleccionar esta página marca solo las filas presentes y actualiza el conteo. |
| Descargas reales | Chrome descargó PDF válidos por la vía individual y consolidada docente. El alumno volvió a descargar su certificado dos veces. |
| Carga, error y reintento | Con un fallo de transporte simulado, se muestra primero la carga, se libera el estado ocupado y la búsqueda real funciona al reintentar. |
| Paginación | Con un control de segunda página simulado, el POST real conserva el término aplicado, descarta el borrador y mueve el foco al estado del listado. |
| Formato tabla | La UI mostró la acción con seis filas sintéticas en el DOM y la ocultó al bajar a cinco. El caso comprueba el umbral visual, sin ejecutar una emisión masiva en formato tabla. |
| Presentación | Chrome renderizó 320, 360, 768 y 1280 px sin desbordamiento horizontal. Las capturas muestran los filtros desplegados y tres alumnos ficticios seleccionados. |

Comando ejecutado desde la raíz del repositorio.

```bash
SKIP_PREPARE_TEST_ACCOUNTS=1 node tests/browser/node_modules/@playwright/test/cli.js test \
  -c tests/browser/playwright.config.mjs \
  01-login.spec.mjs 02-admin.spec.mjs 05-downloads.spec.mjs 06-docente.spec.mjs \
  --grep 'docente |docente$|paginación conserva|alumno descarga|formato tabla se habilita' \
  --output=/tmp/valk-fase2-playwright-verificado
```
