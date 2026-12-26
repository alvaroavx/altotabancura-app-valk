# Valk · Fase 1

Base visual institucional, acceso y «Mi certificado». La hoja de estilo usa la marca aprobada con Grid y Flexbox, alcance por vista y tipografía local. El acceso muestra instrucciones junto a sus campos. Al entrar como alumno, el foco pasa a «Mi certificado» y la descarga queda antes de los datos personales y las vacunas. Las fichas móviles conservan los campos de las tablas de escritorio. Se mantiene el correo vigente `vacu.altotabancura@gmail.com`.

La retroalimentación observa las solicitudes existentes de Valk. Mantiene la acción de autenticación, el token CSRF, los contratos de sesión y el flujo de emisión y descarga. El botón de descarga indica el inicio de la entrega al navegador. Logo y fuentes se alojan localmente con las licencias OFL incluidas para Inter y Heebo.

## Comparación visual

| Vista | Móvil · 360 px | Escritorio · 1280 px |
|---|---|---|
| Acceso | [Antes](../ux-fase-0/evidencia/actual-acceso-360.png) · [Fase 1](evidencia/acceso-360.png) | [Antes](../ux-fase-0/evidencia/actual-acceso-1280.png) · [Fase 1](evidencia/acceso-1280.png) |
| Alumno | [Antes](../ux-fase-0/evidencia/actual-alumno-360.png) · [Fase 1](evidencia/alumno-360.png) | [Antes](../ux-fase-0/evidencia/actual-alumno-1280.png) · [Fase 1](evidencia/alumno-1280.png) |

Las capturas muestran el laboratorio local y una ficha ficticia. Los originales de Fase 0 siguen en su carpeta.

## Fuentes en IIS y fallback

El `web.config` vigente reescribe las rutas hacia `index.php`. Valk permite exactamente `res/alto-tabancura/inter.woff2` y `res/alto-tabancura/heebo.woff2` con MIME `font/woff2`. Esta entrega evita depender de un mapa MIME estático en IIS. Las fuentes se solicitan desde el mismo origen y el CSS usa `system-ui, sans-serif` como alternativa. El despliegue futuro debe comprobar HTTP 200, MIME y carga efectiva en IIS/SmarterASP durante la ventana autorizada.

## Estado de la revisión

La vista docente se implementó posteriormente; su alcance y validaciones están en [Fase 2](../ux-fase-2/README.md). El 26 de diciembre de 2026 Álvaro compartió capturas actuales de alumno en escritorio y móvil y señaló que la vista se ve bien. Se conserva el diseño actual. Las capturas no comprueban el foco inicial ni sustituyen las pruebas de accesibilidad.

La prueba con lector de pantalla queda como criterio de aceptación. El árbol de accesibilidad de Chrome permite verificar roles y nombres programáticos, pero la experiencia de lectura se debe comprobar con un lector activo.

## Resultado de regresión local

- Chrome completó el ingreso, mostró los errores para campos vacíos y una cuenta inexistente, y autenticó al alumno ficticio.
- La ficha mostró sus datos y vacunas. El botón disparó la descarga efectiva. El servidor devolvió `200 application/pdf`, el archivo tenía firma PDF válida y se verificó el nombre ficticio en el contenido. Tras cerrar sesión, el mismo enlace devolvió 401.
- Acceso y alumno se comprobaron a 320, 360, 768 y 1280 px sin desbordamiento horizontal. También se verificaron al 200 % mediante el zoom nativo de Chrome, con ancho efectivo de 640 px. Se recorrieron controles por teclado en acceso y alumno, incluida navegación inversa y activación con Enter.
- Ambas fuentes devolvieron `200 font/woff2` en el laboratorio. Al bloquearlas en el navegador, el acceso se mantuvo utilizable a 320 px con la tipografía del sistema.
- El árbol de accesibilidad de Chrome expuso el encabezado de la ficha y el botón con sus nombres esperados. La prueba audible con lector de pantalla y la comprobación de entrega de fuentes en IIS/SmarterASP permanecen pendientes.
