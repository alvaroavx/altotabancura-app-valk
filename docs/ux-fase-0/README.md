# Alto Tabancura · Fase 0

[**Abrir el prototipo local**](index.html). La barra superior alterna entre Acceso, Alumno, Docente y Administrador. El diseño responde al ancho de la ventana. Los formularios, las búsquedas y los botones ilustran la interacción con datos ficticios. El prototipo funciona sin red y las acciones se simulan en el navegador.

## Identidad institucional

Se inspeccionaron el [sitio oficial](https://altotabancura.cl/), el [kit Elementor](https://altotabancura.cl/wp-content/uploads/elementor/css/post-32.css), la [portada](https://altotabancura.cl/wp-content/uploads/elementor/css/post-28.css), el [encabezado](https://altotabancura.cl/wp-content/uploads/elementor/css/post-25.css), el [pie](https://altotabancura.cl/wp-content/uploads/elementor/css/post-139.css) y el [logotipo original](https://altotabancura.cl/wp-content/uploads/2024/07/logo-vacunatorio-1.jpg).

| Elemento | Verificado en el sitio | Aplicación propuesta |
|---|---|---|
| Marca | La cabecera y el pie emplean el mismo JPG horizontal blanco y azul de 1600 × 474. El isotipo está integrado a la izquierda y el azul dominante de la imagen coincide con `#0A37AA`. | Conservar el JPG completo, proporción 3,38:1 y ancho fluido de 136–216 px. El archivo oficial se incluye para revisión interna. Confirmar el permiso institucional de reutilización antes de redistribuirlo. |
| Colores | `#0A37AA` en navegación, `#09205A` al interactuar con ella, `#17224D` en texto, `#3393F0` en el kit de botones, `#0F45CF` en portada, `#EDF1FC` y `#FFFFFF` en superficies. El kit también declara `#EFFFFF`, `#6EC1E4`, `#54595F`, `#7A7A7A` y `#61CE70`. | `#0A37AA` para la acción principal, `#09205A` al interactuar, `#17224D` para texto y `#EDF1FC` para contexto. Blanco sobre `#0A37AA` da 9,81:1 y sobre `#3393F0` da 3,20:1. Reservar el celeste para detalles que no dependan de texto blanco pequeño. `#0E7C86` y `#EF7800` carecen de evidencia como base de identidad en los recursos revisados. |
| Tipografía | Inter 600–700 para títulos, con escala institucional 72 / 48 / 36 / 24 / 18 / 14 px. Heebo para cuerpo de 16 px, 14 px para elementos secundarios y alrededor de 15 px para CTA. Roboto y Roboto Slab están declaradas en la configuración genérica del kit. | Inter local de 28–42 px para títulos, 20 px para secciones. Heebo local de 16 px para cuerpo y 14 px para ayudas. Alternativa de sistema `system-ui, sans-serif`. Las fuentes WOFF2 Latin descargadas de Google Fonts llevan sus licencias OFL adjuntas. |
| Geometría | Botones con radio de 30 px; portada con paneles de 10 px y sombra de 0 10 px 20 px al 10 %. Encabezado con filas de contacto y navegación, iconos pequeños junto a enlaces y CTA destacado. | Radios 30 / 10 / 8 px para acción, panel y campo. Espaciado 4 / 8 / 12 / 16 / 24 / 32 / 48 px. Sombra suave solo para el acceso y diálogos. Controles de 44 px cuando el componente lo permite. Las acciones esenciales tienen texto. |
| Lenguaje y composición | Trato directo, ayuda visible y canales institucionales. El sitio reordena su cabecera y navegación en 767 y 1024 px. La portada usa fotografía e iconografía comercial que contextualizan servicios. | Mantener el tono directo y los canales reales. En móvil, una tarea por bloque y formulario antes de ayuda. Las pantallas operativas privilegian contenido sobre fotografía. El correo de ayuda en Valk difiere del publicado en el sitio. El prototipo y la implementación mantienen el correo de soporte vigente de Valk. La titularidad del canal definitivo se confirmará con el cliente. |

**Tokens.** Los valores ejecutables están en [prototipo.css](prototipo.css). Los colores nuevos son fondo `#F7F9FD`, texto secundario `#485477`, separador `#D9E2F3`, borde de control `#7886A4` y peligro `#9F2444`. Texto secundario sobre lavanda da 6,62:1 y el borde de control sobre blanco 3,66:1. En el [acceso](index.html?vista=acceso) se ven campos, ayuda y acción primaria; en [alumno](index.html?vista=alumno), ficha y vacunas; en [docente](index.html?vista=docente), filtros, selección, resultados y paginación; en [administración](index.html?vista=admin), navegación, formularios, catálogos y confirmación de ejemplo.

## Capturas

| Vista | Valk actual | Propuesta |
|---|---|---|
| Acceso | [360](evidencia/actual-acceso-360.png) · [768](evidencia/actual-acceso-768.png) · [1280](evidencia/actual-acceso-1280.png) | [360](evidencia/propuesta-acceso-360.png) · [1280](evidencia/propuesta-acceso-1280.png) |
| Alumno | [360](evidencia/actual-alumno-360.png) · [768](evidencia/actual-alumno-768.png) · [1280](evidencia/actual-alumno-1280.png) | [360](evidencia/propuesta-alumno-360.png) · [1280](evidencia/propuesta-alumno-1280.png) |
| Docente | [360](evidencia/actual-docente-360.png) · [768](evidencia/actual-docente-768.png) · [1280](evidencia/actual-docente-1280.png) | [360](evidencia/propuesta-docente-360.png) · [1280](evidencia/propuesta-docente-1280.png) |
| Administrador | [360](evidencia/actual-admin-360.png) · [768](evidencia/actual-admin-768.png) · [1280](evidencia/actual-admin-1280.png) | [360](evidencia/propuesta-admin-360.png) · [1280](evidencia/propuesta-admin-1280.png) |

Estados de ejemplo en móvil. [Error de acceso](evidencia/propuesta-acceso-error-360.png) · [Error de descarga](evidencia/propuesta-alumno-error-360.png) · [Búsqueda sin resultados](evidencia/propuesta-docente-vacio-360.png) · [Formulario de edición](evidencia/propuesta-admin-formulario-360.png).

Las capturas actuales corresponden a Chrome contra la instancia local activa en 18081 y su base existente. La ficha corresponde al alumno de prueba. Se ocultaron valores de catálogos en administración y el identificador de la cuenta visible en las capturas operativas. El frontend se encontraba bajo trabajo concurrente.

## Hallazgos y verificación

| Categoría | Evidencia de la fase y tratamiento |
|---|---|
| Presentación | Acceso desborda 8 px en los cuatro anchos medidos. En 360 px conserva dos columnas comprimidas y el blanco sobre el celeste declarado da 1,53:1. Alumno ocupa 608 px a 320 y 360 por tablas de 600 px. La tabla docente mide 345 px con viewport de 320 y el contenido de catálogos administrador mide 423 px a 360. Llevar el scroll al componente cuando sea imprescindible y ofrecer ficha vertical en móvil. |
| Interacción frontend | A 360 px se comprobó que el menú docente cambia de oculto a visible. Pasa a ser un control cercano a la búsqueda. Se verificó en código que la selección actúa sobre la página y que el formato tabla requiere más de cinco filas. En el prototipo se activó ese formato al marcar la página y se desactivó al cambiar de página. |
| Interacción por reproducir | Reinicios de filtros, solicitudes duplicadas, paginación extrema y recuperación tras errores requieren casos controlados con la versión de referencia congelada. El código tiene llamadas separadas para resultados y paginación. Esa separación es el contrato vigente; se medirá antes de atribuirle redundancia. |
| Posibles defectos funcionales | Dosis repetidas, acción incorrecta de formularios, edición de docente y cambios de persistencia de dosis quedan pendientes de reproducción funcional con fixtures. La fase visual solo puede corregir presentación, foco o mensajes. Añadir dosis conserva el momento de persistencia existente. Las confirmaciones deben preceder la acción existente y enviarla una sola vez. |

En el prototipo se comprobaron los cuatro perfiles en 320/360/768/1280 px sin desbordamiento global, las dos fuentes cargadas, foco inicial en el enlace de salto, recorrido hacia los campos de acceso con Tab, envío con Enter, cierre de los diálogos con Escape, estados de error y reflujo con CSS `zoom: 2` a 1280 px. Esta última prueba aproxima ampliación del contenido; queda pendiente zoom nativo del navegador, recorrido completo de teclado y lector de pantalla. Las capturas y el contraste de pares seleccionados documentan la revisión de diseño, con conformidad WCAG 2.2 AA pendiente de validar sobre la implementación. [WCAG 2.2](https://www.w3.org/TR/WCAG22/)

## Compatibilidad y decisión técnica

| Contrato | Guardia de implementación |
|---|---|
| Sesión, CSRF, permisos, descarga y PDF | Mantener `Autentificar`, `LoadMidBlock` y `$.RawData`, resultados de los handlers y entrega protegida. Para cualquier acceso por fila confirmar que usa la selección individual ya permitida, incluida la ruta actualmente utilizada. Los botones de descarga del prototipo son demostrativos. |
| Búsqueda y estado | Conservar `#alumno`, `#filtros_data`, todos sus `data-tipo`/ `data-valor`, `#resultstable`, tamaño de página y nombres exactos enviados al servidor. Enviar la búsqueda desde un botón mantiene los mismos filtros y contratos. Revisar listeners que disparan consultas y los que enlazan filtros dependientes. |
| Edición y overlays | Mantener `#usuarioform`, `.formulario`, `#fondo`, atributos `name`, `data-idusuario` y selectores de apertura/cierre. Conservar payloads, orden de operaciones y escritura de dosis. |
| Pruebas existentes | Preservar los contratos textuales `Descargar certificado`, `Seleccione un filtro para comenzar` en estado inicial y `Nuevo Alumno`. Revisar todas las aserciones de texto antes de cambiar etiquetas. `tests/run.sh` conserva una precondición de `src/out` que debe reconciliarse con el contrato vigente en una revisión de pruebas. |

| Alternativa | Balance para Valk |
|---|---|
| **CSS encapsulado, recomendada** | Grid, Flexbox, componentes y alcance bajo una clase de aplicación. Funciona con fragmentos AJAX, sin compilación y sin JS de terceros. Permite recuperar foco y estilos de controles frente al reset de `valk.core.css` por especificidad local. Los diálogos y eventos se validan de forma independiente. |
| **Bootstrap 5.3 local selectivo** | Su grilla y utilidades sirven sin compilación si se entrega CSS precompilado. Importarlo completo introduce Reboot y selectores genéricos sobre Valk. Componentes JS como modal y offcanvas requieren integrar montaje, foco y limpieza en fragmentos AJAX. El proyecto ya tiene una referencia Bootstrap comentada. La carga parcial exige producir y mantener un artefacto adicional. [Grilla de Bootstrap](https://getbootstrap.com/docs/5.3/layout/grid/) |

**Recursos y publicación futura.** El mapeo de MIME de `AlphonseServeFile` omite WOFF y WOFF2. En la fase base verificar un recurso estático servido directamente por Apache e IIS. Si el archivo pasa por Valk, presentar el ajuste de rutas y MIME para aprobación o usar temporalmente fuentes del sistema. Mantener URLs relativas para los recursos de diseño y verificar las referencias HTTP heredadas cuando exista HTTPS. Distinguir los bundles `sv/sx` de los JS y verificar regeneración y versión del recurso con una caché fría y otra existente antes de preparar el paquete FTP.

## Implementación incremental

La aprobación del diseño da paso a la implementación. Las revisiones se pueden hacer por perfil y siguen el orden de dependencia de la base visual.

| Fase | Entrega verificable |
|---|---|
| 1 · Base, Acceso y Alumno | Tokens, cabecera, controles y estados. Validar autenticación, descarga de ficha ficticia, accesibilidad y reflujo. |
| 2 · Docente | Búsqueda explícita, panel de filtros, resultados y selección por página. Validar restricción por universidad, formatos y solicitudes con los contratos vigentes. |
| 3 · Administrador | Navegación de alumnos, docentes y catálogos, formularios y confirmaciones. Validar alta, edición, eliminación, dosis y retorno al contexto con los casos acordados. |
| 4 · Validación integral | Comparar regresión por rol, PDF, teclado, lector de pantalla, zoom nativo, vistas móviles y estados de red. Preparar manifiesto de publicación manual, invalidación de caché y reversión. |

Para la revisión actual, contrastar especialmente la posición de **Descargar certificado**, el agrupamiento de administración y la densidad de resultados en móvil.


## Ajustes aprobados para la etapa docente

Las fichas móviles agrupan nombre, RUT y carrera con selección a la derecha y conservan la ficha y descarga al pie. La barra de selección muestra acciones solo al marcar alumnos. Permanece junto a resultados en el flujo normal y evita tapar filas o controles. La implementación y la evaluación con listados reales corresponden a la Fase 2.
