# 12 · Pendientes

Trabajo conocido y no comprometido. Los riesgos de seguridad están en [Seguridad y permisos](04-seguridad-y-permisos.md#riesgos-abiertos).

## Funcionamiento

| Pendiente | Detalle |
|---|---|
| Impedir en el servidor que se elimine un registro en uso | Hoy solo lo impide la interfaz |
| Guardar la ficha y sus dosis en una sola operación | Si falla una parte, la otra queda guardada |
| No crear la dosis hasta guardar | Una interrupción deja una dosis «SIN INFORMACIÓN» |
| Calcular el ingreso con el RUT nuevo al corregirlo | Hoy hay que guardar dos veces |
| Crear administradores desde el portal | Hoy se hace por SQL |
| Recuperación de contraseña para docentes | Depende de habilitar el correo |
| Avisar el progreso de una descarga grande | No se ha medido la emisión de 100 a 500 alumnos |

## Datos

| Pendiente | Detalle |
|---|---|
| Unificar catálogos duplicados | Hay universidades y carreras repetidas. La clínica debe aprobar la lista |
| Impedir nombres repetidos al crear | Sin distinguir mayúsculas ni tildes |
| Revisar fechas de nacimiento perdidas | Una versión anterior de la ficha podía borrarlas. Falta saber cuántas, comparando respaldos |
| Retirar de producción las cuentas y registros de prueba | Cuando el responsable lo indique |

## Operación

| Pendiente | Detalle |
|---|---|
| Publicación con un script | Comparar huellas, subir solo lo distinto y respaldar |
| Vigilar los errores | Hoy se revisa a mano `log/php_errors.log` |
| Limpiar documentos `Failed` antiguos | Definir cuánto conservarlos |

## Código

| Pendiente | Detalle |
|---|---|
| Retirar el [código sin uso](01-arquitectura.md#código-presente-que-no-se-usa) | Incluye librerías de login social y subida de archivos |
| Quitar mensajes de consola en `jxCertificado.js` | Escriben la dirección del certificado |
