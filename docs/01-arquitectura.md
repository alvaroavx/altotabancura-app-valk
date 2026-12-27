# 01 · Arquitectura

Monolito PHP. `index.php` entrega una página casi vacía y todo el contenido llega por AJAX como fragmentos de HTML. PHP no escribe consultas SQL: llama procedimientos almacenados.

```mermaid
flowchart LR
    N["Navegador<br/>jQuery + gate/js"] -->|"GET /"| I["index.php"]
    N -->|"POST /g"| A["alphonse.php<br/>router"]
    N -->|"GET /o/id.pdf"| A
    I --> A
    A --> G["gatekeeper.php<br/>+ actions.php"]
    G --> O["gate/omega · valk/ro<br/>handlers"]
    O --> C["gate/class<br/>modelos"]
    C --> W["Wiss → Steins → SqlServer"]
    W --> D[("SQL Server")]
    O --> P["Certificado (FPDF)<br/>en memoria"]
```

## Plataforma

| Pieza | Producción | Laboratorio |
|---|---|---|
| PHP | 8.5 en SmarterASP | 8.5.12 en Docker |
| Servidor web | IIS, `web.config` | Apache, `.htaccess` |
| SQL Server | 2016 | 2019, compatibilidad 130 |
| Dirección | `http://`, sin HTTPS | `http://127.0.0.1:<puerto>` |

PHP necesita `sqlsrv`, `mbstring`, `openssl`, `gd`, `curl` y `zip`. Todas las rutas se reescriben a `index.php`.

## Código fuente

| Ruta | Contenido |
|---|---|
| `index.php` | Página base y versión de los estilos y scripts del portal |
| `manifest.php` | Dirección del sitio, entorno y módulos activos |
| `gate/actions.php` | Acciones que el navegador puede pedir, con sus permisos |
| `gate/construct.php` | Módulos que carga la aplicación |
| `gate/shortcut.php`, `gate/var.php` | Rutas amigables y variables |
| `gate/class/c*.php` | Modelos: cada método llama un procedimiento |
| `gate/omega/x*.php` | Handlers: reciben `$data` y escriben HTML |
| `gate/js/jx*.js` | Cliente por módulo. Se publica unido en `cache/jx1.0.js` |
| `gate/js/alto-tabancura*.js` | Comportamiento del portal: común, docente, administrador y recorrido |
| `gate/css/alto-tabancura*.css` | Estilos del portal: común, docente y administrador |
| `gate/css/sx*.css` | Estilos por módulo. Se publican unidos en `cache/sx1.0.css` |
| `valk/` | Framework: router, despacho, servicios, utilidades y cliente base |
| `valk/ro/rLogin.php` | Ingreso y cierre de sesión |
| `cache/` | Paquetes de JavaScript y CSS, versionados en Git |
| `res/` | Logo, firma, iconos y tipografías |
| `out/` | Salida de exportaciones a Excel. Los certificados no se guardan |
| `vendor/` | Librerías copiadas a mano |

### Librerías

| Librería | Versión | Uso |
|---|---|---|
| FPDF | 1.81, adaptada a PHP 8.5 | Certificados |
| jQuery | 3.3.1 | Cliente |
| DataTables | 1.10.19 | Tablas |
| jQuery Validate, base64, mousewheel, ui.widget | — | Cliente |
| PHPMailer | 6.0.6 | Correo, sin uso efectivo |

`vendor/Facebook`, `vendor/Google` y `vendor/Jodit` están desactivadas en `manifest.php`.

### Código presente que no se usa

- `gate/class/cNeodoc.php` y `gate/alfa/aUsuario.php`.
- `valk/gate.php`, `valk/keys.php`, `valk/ro/rUploader.php` y `valk/mu/cUploadHandler.php`: ninguna ruta los carga.
- Chat, login social, registro y recuperación de contraseña: el código existe, pero la interfaz no los ofrece.
- `Excel()` en `valk/tools/tExcel.php`: nada la llama.

## Una petición a `/g`

1. `$.RawData("Accion", {...})` arma `rawdata`: pares `<njong>clave<alvax>valor`, codificados en URL y Base64. Es una codificación, no un cifrado.
2. `gatekeeper.php` valida en este orden: método y formato, acción registrada, parámetros obligatorios, sesión, perfil, token CSRF y autorizador del recurso.
3. Las lecturas liberan la sesión para que las peticiones de una misma pantalla se atiendan en paralelo.
4. El handler escribe HTML. La respuesta se comprime con gzip y trae el token CSRF vigente en `X-Valk-CSRF-Token`.

| Código | Significado |
|---|---|
| 400 | Solicitud mal formada o alumno sin vacunas |
| 401 | Sin sesión. El cliente vuelve al ingreso |
| 403 | Perfil, token o recurso no autorizado |
| 404 | Acción, archivo o documento inexistente |
| 500 | Error interno. El detalle va a `error_log` y solo lo ve el administrador |

`valk.core.js` muestra los errores en un aviso común.

## Rutas

| Ruta | Respuesta |
|---|---|
| `/` y `/dashboard`, `/resultados`, `/alumnos`, `/universidades`, `/carreras` | Página base |
| `/g` | Acciones, solo `POST` |
| `/o/<32 hex>.pdf` | Certificado, solo con sesión y autorización |
| `/o/<nombre>.xlsx` | Exportación guardada en `out/` |
| `/k/*` | Paquetes de `cache/` |
| `/res/*`, `/static/*`, `/gate/js/*`, `/gate/css/*`, `/valk/js/*`, `/valk/css/*`, `/vendor/*` | Archivos estáticos con extensión permitida |
| `/e/<código>` | Retorno de login social, sin uso |

Cualquier otra ruta con extensión responde 404. Las tipografías solo se sirven desde `res/alto-tabancura/`.

## Configuración

`Params()` convierte los arreglos de configuración en constantes: `$Manifest['Entorno']['DBServer']` pasa a ser `Entorno_DBServer`.

Los valores privados se leen con `ValkConfig()`: primero la variable de entorno y luego `valk-private/config.php`, una carpeta hermana de la raíz web que devuelve un arreglo PHP. No se versiona.

| Clave | Uso |
|---|---|
| `APP_DB_HOST`, `APP_DB_PORT`, `APP_DB_NAME`, `APP_DB_USER`, `APP_DB_PASSWORD` | Base de datos |
| `APP_OUTPUT_DIR` | Carpeta de salida. Por defecto, `out/` |
| `VALK_OPENSSL_KEY`, `VALK_OPENSSL_IV` | Cifrado de `/e/` |
| `VALK_FACEBOOK_ID`, `VALK_FACEBOOK_SECRET` | Login social, sin uso |

Estas solo se leen como variables de entorno:

| Clave | Uso |
|---|---|
| `APP_ENV=local` | Activa el laboratorio en `manifest.php` y `gate/var.php` |
| `APP_BASE_URL`, `APP_DEBUG` | Dirección y errores visibles en el laboratorio |
| `VALK_SESSION_IDLE_TIMEOUT` | Segundos de inactividad. Por defecto, 1800 |
| `VALK_SESSION_COOKIE_SECURE` | Fuerza la marca `Secure` de la cookie |

## Caché de JavaScript y CSS

Los archivos estáticos se sirven con un año de caché. Para que el navegador reciba un cambio, tiene que cambiar su versión:

| Qué cambió | Qué hacer |
|---|---|
| `gate/js/alto-tabancura*.js` o `gate/css/alto-tabancura*.css` | Subir su `?v=` en `index.php` |
| `gate/js/jx*.js` | `php scripts/build-bundles.php`. La versión es la fecha del archivo |
| `valk/js/v1.0/valk.*.js` | Subir `MinorVersion` en `valk/mu/v1.0/Scripts.php` y el mismo valor en `cache/jv1.0.php`, y ejecutar `php scripts/build-bundles.php` |
| `gate/css/sx*.css` | Evitarlo: `cache/sx1.0.css` se enlaza sin versión y el navegador conserva la copia anterior. Escribir la regla en `alto-tabancura*.css` |
| `valk/css/v1.0/` | Evitarlo por lo mismo. Si es imprescindible, actualizar `cache/sv1.0.css` y su `?v=` en `cache/sv1.0.php` y en `valk/mu/v1.0/Styles.php` |

`tests/bundles.sh` falla si los paquetes de JavaScript no coinciden con sus fuentes.
