# 04 · Seguridad y permisos

El portal trata datos de salud identificados por RUT. En Chile aplican al menos las leyes 19.628, 20.584 y 21.719; su alcance debe revisarlo un especialista.

## Permisos por perfil

| Capacidad | Alumno | Docente | Administrador |
|---|:-:|:-:|:-:|
| Ver sus datos y vacunas | sí | | |
| Descargar certificados | el propio | de su universidad | todos |
| Buscar y filtrar alumnos | | de su universidad | todos |
| Descargar varios o en formato tabla | | sí | sí |
| Crear, editar y eliminar registros | | | sí |

El perfil sale de `IdTipoUsuario` al ingresar y se guarda en `Sesion('perfil')`. `Sesion('admin')` pertenece a un sistema de permisos sin uso: no sirve para autorizar.

## Controles vigentes

| Control | Dónde |
|---|---|
| Solo se ejecutan las acciones registradas, según perfil | `gate/actions.php`, `valk/gatekeeper.php` |
| Token CSRF en el ingreso y en toda escritura | `ValidaCsrfToken()` |
| El listado limita al docente a su universidad, aunque el navegador envíe otra. Excepción: `LoadResultados`, en riesgos abiertos | `Usuario::GetPaginado()`, `Usuario::GetPaginadoTotal()` |
| Certificados autorizados por alumno, al emitir y otra vez al descargar | `CertificateAuthorization`, `spValk11_*` |
| Los certificados se generan en memoria y no se guardan en disco | `ConstruirCertificadoDocumento()` |
| La descarga exige sesión y que la haya emitido esa misma sesión | `valk/alphonse.php` |
| Sesión renovada al ingresar, 30 minutos de inactividad, cookie `HttpOnly` y `SameSite=Lax` | `valk/loader.php`, `tSesion.php` |
| Archivos solo dentro de carpetas y extensiones permitidas | `AlphonseContainedFile()` |
| Valores SQL siempre como parámetros | `valk/mu/v1.0/SqlServer.php` |
| Secretos fuera del repositorio | `ValkConfig()`, `valk-private/config.php` |
| Detalle de errores solo para el administrador | `valk/gatekeeper.php` |

Una acción nueva sobre datos de un alumno necesita comprobar el perfil **y** la pertenencia del registro.

## Riesgos abiertos

| Prioridad | Riesgo | Qué hacer |
|---|---|---|
| Crítica | **Sin HTTPS.** Contraseñas, sesión y datos de salud viajan sin cifrar | Activar TLS, forzar la redirección y marcar la cookie como `Secure` |
| Crítica | **La contraseña del alumno se deduce de su RUT** | Contraseña inicial aleatoria y cambio al primer ingreso. Requiere cambiar `spIns_Usuario` |
| Alta | **Un docente puede consultar alumnos de otras universidades** pidiendo directamente `LoadResultados`: entrega nombre, RUT y fecha de nacimiento sin aplicar su universidad. La interfaz ya no la usa. Visto en el código, sin reproducir | Quitarla de `gate/actions.php` junto con `$.LoadResultados`, o fijar la universidad en `Usuario::Get()` |
| Alta | Contraseñas en SHA-1 sin sal | Migrar a `password_hash` |
| Alta | **Sin límite de intentos.** El mensaje de bloqueo existe en `rLogin.php`, pero la base no cuenta intentos | Límite por cuenta y origen |
| Alta | Datos escritos sin escapar en las vistas de administración y catálogos | Escapar en cada `echo`, empezando por los campos editables |
| Alta | La contraseña de SQL estuvo en el historial de Git | Confirmar si se rotó y rotarla si no |
| Alta | La cuenta de la aplicación tiene más permisos de los necesarios en producción | Dejar `CONNECT` y `EXECUTE` |
| Media | El servidor acepta eliminar registros en uso; solo lo impide la interfaz | Validar en los `spDel_*` |
| Media | No queda registro de quién consultó o modificó una ficha | Auditoría en SQL |
| Media | El código de validación es el MD5 del RUT: se puede calcular y no hay página para verificarlo | Código aleatorio y consulta pública |
| Media | jQuery 3.3.1 y PHPMailer 6.0.6 están desactualizados | Actualizar jQuery con pruebas y retirar PHPMailer |
| Media | Faltan cabeceras como CSP, `X-Frame-Options` y `X-Content-Type-Options` | Agregarlas en `web.config` o PHP |
| Media | Si alguien activa el correo, los mensajes van a una casilla fija ajena a la clínica | Retirar `valk/mu/v1.0/Mail.php` o corregirlo antes de usarlo |
| Media | `Registrar`, `RecoverPass` y `RecoverPassPush` son públicas y no funcionan | Quitarlas de `gate/actions.php` |
| Baja | Quedan copias `.zip` antiguas en `backup/`, dentro de la raíz web. La reescritura impide descargarlas | Moverlas fuera |

## Cuidado de los datos

- `data/` y `backup/` contienen información real y credenciales. Están fuera de Git y deben seguir así.
- Las pruebas usan cuentas ficticias, pero las copias se restauran desde un respaldo real: no guardar capturas, trazas ni respuestas.
- Los informes muestran conteos o huellas, nunca filas.
