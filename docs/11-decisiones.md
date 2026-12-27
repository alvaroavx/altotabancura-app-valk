# 11 · Decisiones

Decisiones vigentes. Cambiarlas requiere acuerdo con el responsable del proyecto.

## Plataforma

| Decisión | Por qué | Revisar si |
|---|---|---|
| PHP 8.5 es la versión soportada | Es la del hosting | El hosting cambia o termina su soporte |
| Valk se mejora por partes; no se reescribe | Conserva las funciones con cambios pequeños y comprobables | Una necesidad no se puede resolver de esa forma |
| El servidor responde HTML y la lógica de datos vive en procedimientos | Es el contrato de toda la aplicación | Aparece otro cliente que necesite datos |
| La configuración privada queda fuera de la raíz web y de Git | Evita publicar secretos | El hosting ofrece un gestor de secretos |
| `data/credenciales.txt` se conserva local y sin versionar | Es la referencia operativa del responsable | Se adopta un gestor de contraseñas |

## Seguridad

| Decisión | Por qué | Revisar si |
|---|---|---|
| Toda acción se registra en `gate/actions.php`; lo demás se rechaza | Evita exponer funciones internas | Una política no cabe en el registro |
| Los errores usan códigos HTTP y un aviso común | El resultado es claro para el cliente, los logs y las pruebas | — |
| Toda escritura exige token CSRF, enviado en una cabecera | La sesión usa cookies | Se deja de usar cookies |
| Alumno: lo propio. Docente: toda su universidad. Administrador: todo | Es la regla aprobada para certificados y listados | La clínica pide limitar por sede o carrera |
| La autorización de certificados se comprueba en PHP y en SQL | Una sola barrera no cubre el cambio de alcance entre emitir y descargar | — |
| No hay enlaces públicos a certificados | Conocer una dirección no prueba autorización | La clínica necesita compartirlos |
| Los certificados se generan en memoria y no se guardan | Evita acumular datos de salud y depender de permisos del hosting | Se exige conservar el PDF exacto emitido |

## Base de datos

| Decisión | Por qué | Revisar si |
|---|---|---|
| La base original y las migraciones van separadas en Git | Permite reconstruir y saber qué cambió | — |
| Las migraciones se pueden repetir, dejan marca de versión y no alteran datos | Reduce el riesgo en producción | Un cambio necesita transformar datos |
| La búsqueda exige todas las palabras y muestra cada alumno una vez | Con «cualquiera» sobraban y se repetían resultados | — |

## Interfaz

| Decisión | Por qué | Revisar si |
|---|---|---|
| Identidad institucional con CSS propio, sin Bootstrap | Mantiene la marca y no interfiere con los estilos de Valk | — |
| Menú de administración de un nivel con seis secciones | Los atajos repetían las mismas acciones | Se agregan secciones que no caben |
| Crear y editar en modales | La edición en la fila era confusa y perdía cambios | — |
| El docente aplica filtros al buscar y la selección vale para la página actual | Evita consultas y descargas inesperadas | — |
| Eliminar pide confirmación y queda inactivo si el registro está en uso | Evita errores y explica el motivo | — |
| El recorrido guiado es solo para administración en escritorio | Ahí está la complejidad y el espacio para explicarla | Otro perfil lo necesita |

## Trabajo

| Decisión | Por qué |
|---|---|
| Las pruebas corren solo en copias desechables identificadas | Protege la base de referencia y los datos reales |
| Si una publicación falla, no se restaura automáticamente | IIS tarda en estabilizarse y el responsable decide |
| La documentación describe solo el presente | El historial está en Git |
