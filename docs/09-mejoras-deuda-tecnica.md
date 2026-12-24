---
doc: mejoras-y-deuda-tecnica
lectura_previa: 08-seguridad.md
---

# 09 · Mejoras propuestas y deuda técnica

> Las mejoras de **seguridad** tienen su propio plan priorizado en
> [`08-seguridad.md`](08-seguridad.md) §5. Este documento cubre el resto: corrección
> funcional, mantenibilidad, rendimiento, operación y experiencia de usuario.

## 1. Matriz de priorización

```mermaid
quadrantChart
    title Impacto vs. Esfuerzo
    x-axis "Bajo esfuerzo" --> "Alto esfuerzo"
    y-axis "Bajo impacto" --> "Alto impacto"
    quadrant-1 "Proyectos mayores"
    quadrant-2 "Hacer primero"
    quadrant-3 "Cuando sobre tiempo"
    quadrant-4 "Evaluar caso a caso"
    "MEJ-02 Versionar la BD": [0.35, 0.95]
    "MEJ-03 Reparar recuperación": [0.30, 0.80]
    "MEJ-04 Confirmar borrados": [0.10, 0.70]
    "MEJ-05 Eliminar código muerto": [0.20, 0.55]
    "MEJ-06 Transacciones": [0.45, 0.75]
    "MEJ-07 Errores al usuario": [0.25, 0.60]
    "MEJ-08 Corregir bugs listados": [0.30, 0.65]
    "MEJ-09 Unificar UTF-8": [0.50, 0.60]
    "MEJ-01 Migrar PHP": [0.85, 0.90]
    "MEJ-10 Separar vista de lógica": [0.90, 0.70]
    "MEJ-11 API JSON": [0.85, 0.60]
    "MEJ-12 Tests": [0.70, 0.75]
    "MEJ-13 Conexiones/pooling": [0.40, 0.45]
    "MEJ-14 CI/CD": [0.55, 0.50]
    "MEJ-15 Accesibilidad y UX": [0.45, 0.40]
```

## 2. Deuda crítica (bloquea la continuidad del sistema)

### MEJ-01 · Mantener la compatibilidad con PHP 8.5
**Estado: implementado el 2026-10-29 · Impacto: alto · Riesgo residual: medio**

El runtime objetivo y productivo es PHP 8.5. La aplicación reemplazó las conversiones
deprecadas, reparó sintaxis y utilidades heredadas, y actualizó el laboratorio a
`sqlsrv` 5.13.3. La suite cubre runtime, codificación, PDF, XLSX, login y certificados.

Trabajo residual:

1. Mantener PHP 8.5 y el driver `sqlsrv` en versiones soportadas.
2. Ejecutar lint y pruebas con `E_ALL` en cada despliegue.
3. Renovar dependencias heredadas por separado (FPDF, PHPMailer y JavaScript).
4. Completar la regresión por rol en el hosting cuando cambie el runtime o sus extensiones.

### MEJ-02 · Versionar el esquema y los procedimientos de la base de datos
**Impacto: crítico · Esfuerzo: medio**

> Estado al 2026-12-01: avance parcial. La línea base reconstruida está en
> `database/baseline/` y la migración de Valk 1.1 en `database/migrations/`. Falta
> confirmar que la línea base coincide íntegramente con producción y adoptar el flujo
> de migraciones numeradas para todo cambio futuro.

🔴 **Este es el riesgo más grave de continuidad del proyecto**, por encima de cualquier
problema del código PHP: **toda la lógica de negocio vive en ~56 procedimientos almacenados
que no están en ningún repositorio.** Si se pierde la base de datos o el proveedor de
hosting da de baja el servicio, **el sistema es irrecuperable**: el código PHP por sí solo
no puede reconstruirse en funcionamiento.

Acciones:
1. Extraer el DDL completo (tablas, índices, claves, restricciones) y los
   `CREATE PROCEDURE` de los 56 procedimientos listados en
   [`03-modelo-datos.md`](03-modelo-datos.md) §2.
2. Versionarlos en `db/schema/` y `db/procedures/` dentro de este repositorio.
3. Adoptar migraciones numeradas para los cambios futuros.
4. Verificar y documentar la política de respaldos del proveedor.

### MEJ-03 · Reparar el flujo de recuperación de contraseña
**Impacto: alto · Esfuerzo: bajo-medio**

Hoy un usuario que olvida su contraseña **no puede recuperarla** (detalle en
[F-07](05-flujos-funcionales.md#f-07--recuperación-de-contraseña-inoperante)).
Son cuatro fallos encadenados que hay que corregir juntos:

1. `Steins::Gate()` debe devolver `ServidorCorreo`, `UsuarioCorreo` y `ClaveCorreo`
   (hoy solo devuelve datos de BD, y `Mail.php:16-18` los espera).
2. Eliminar el bypass `if (1 == 2)` de `Mail.php:44`.
3. Registrar `recover` en `gate/shortcut.php` para que la URL del enlace funcione.
4. Unificar el hash: `Autentificar` envía la contraseña sin transformar y
   `RecoverPassPush` envía MD5 — hay que decidir un único punto de hasheo (ver SEC-13).
5. Descomentar el enlace "Recuperar Contraseña" del formulario (`rLogin.php:12`).

## 3. Corrección funcional

### MEJ-04 · Añadir confirmación a las acciones destructivas
**Impacto: alto · Esfuerzo: muy bajo**

`$.DeleteUsuario`, `$.DeleteDocente`, `$.DeleteVacuna`, `$.DeleteSede`,
`$.DeleteUniversidad` y `$.DeleteCarrera` se ejecutan **con un solo clic, sin confirmación**.
Un clic accidental en el ícono de papelera —que está junto al de editar— borra el registro.

Corrección: diálogo de confirmación (el proyecto ya tiene `$.BlockModal`, `valk.core.js:139`),
o mejor, **borrado lógico con papelera y opción de restaurar**.

### MEJ-06 · Introducir transacciones en las operaciones compuestas
**Impacto: alto · Esfuerzo: medio**

Guardar un alumno con sus vacunas son **N+1 peticiones HTTP independientes** originadas
en el navegador (`jxUsuario.js`, `$.SaveUsuario` → `$.SaveVaccines`). Si el navegador se
cierra o falla una llamada intermedia, los datos quedan a medio escribir, sin forma de deshacerlo.

Corrección: un único endpoint que reciba el conjunto completo y un procedimiento almacenado
que envuelva las escrituras en `BEGIN TRAN / COMMIT / ROLLBACK`.

### MEJ-07 · Mostrar errores comprensibles al usuario
**Impacto: medio-alto · Esfuerzo: bajo**

Hoy, cuando algo falla:
- los errores de SQL Server se devuelven como HTML crudo y se pintan en la página
  (`SqlServer.php:44-52`);
- los errores de PHP están silenciados (`error_reporting(0)`) ⇒ el usuario ve una **pantalla en blanco**;
- `$.ajax` no define ningún manejador `error` (está comentado en `valk.watchdog.js:41-50`)
  ⇒ un fallo de red deja el indicador de carga girando indefinidamente.

Corrección: capturar errores en el servidor, registrarlos en un log estructurado y devolver
un mensaje genérico; añadir un manejador `error` global en `$.ajaxSetup`.

### MEJ-08 · Corregir defectos identificados

| ID | Defecto | Ubicación | Efecto |
|---|---|---|---|
| BUG-01 | `$Permisos[0]['Estado']` sobre un array indexado por `IdPermiso` | `valk/ro/rLogin.php:99` | La sesión `admin` nunca se fija; `gate/alfa/` nunca se carga |
| BUG-02 | `IniciarSesion()` se llama con **2 argumentos** de 4 en el flujo de recuperación | `valk/ro/rLogin.php:309` | `IdTipoUsuario` y `IdUniversidad` indefinidos ⇒ perfil incorrecto |
| BUG-03 | `LoadPaginacion` recorre `$Busqueda` como si fuera una lista, pero `GetPaginadoTotal` ya devuelve `[0]` | `xUsuario.php:388-393` | Cálculo del total frágil |
| BUG-04 | `GetPaginadoTotal` se invoca con **9 argumentos** y solo acepta 6 | `xUsuario.php:376-386` vs. `cUsuario.php:59` | Los 3 sobrantes se descartan silenciosamente |
| BUG-05 | `$V['Fecha']->format(...)` sin comprobar `null` | `xVacuna.php:107,134`; `cCertificado.php:158-163` | *Fatal error* si la fecha es nula |
| BUG-06 | `$.ResultadosPorSede` usa `setTimeout(…, 500)` en paralelo a la petición del filtro | `jxUsuario.js` | Condición de carrera: la tabla puede pintarse con el filtro anterior |
| BUG-07 | `$.LoadSelectVacuna` invoca `LoadSelectSede` (copiar-pegar) | `jxVacuna.js:9-17` | Rellena el `<select>` de vacunas con sedes |
| BUG-08 | El bucle de shortcuts tiene un `break` incondicional | `alphonse.php:166` | Solo se evalúa el primer segmento de la URL |
| BUG-09 | `header("location:")` con valor vacío al final del router | `alphonse.php:172` | Cabecera inválida; funciona por accidente |
| BUG-10 | Regex de `fonts` con el literal `(PENDIENTE)` | `alphonse.php:43` | La rama nunca coincide; el bloque `/u/` está vacío |
| BUG-11 | `$ps` usado fuera de su bucle `foreach` | `valk/mu/v1.0/Scripts.php:63` | Usa el `Async` del último elemento iterado |
| BUG-12 | `switch` con `break` duplicado tras `default` | `valk/ro/rLogin.php:87-89` | Código inalcanzable |
| BUG-13 | `<div class=">vacunarow"` — comilla sobrante en el nombre de clase | `xVacuna.php:97` | El estilo no aplica a ese contenedor |
| BUG-14 | `<td>` sin cerrar y `</td>` duplicado | `xCarrera.php:69,90` | HTML inválido |
| BUG-15 | Nombre de archivo del PDF consolidado con resolución de 1 segundo | `xCertificado.php:62` | Dos peticiones simultáneas se pisan |
| BUG-16 | `PostgreSql::Ejecutar()` referencia `constant('Debug_Steins')`, que no está definida | `PostgreSql.php:22` | *Fatal error* si se usara PostgreSQL |
| BUG-17 | El heartbeat no tiene bucle (su `setTimeout` está comentado) | `valk.watchdog.js:15-30` | No detecta expiraciones de sesión posteriores |
| BUG-18 | `Excel()` (`tExcel.php`) nunca se invoca desde la aplicación | — | Funcionalidad de exportación no disponible pese a estar implementada |

### MEJ-09 · Unificar la codificación de caracteres
**Impacto: medio · Esfuerzo: medio**

La cadena `utf8_decode` en la entrada → `utf8_encode` selectivo en algunos campos →
`utf8_decode` para FPDF (detallada en [`03-modelo-datos.md`](03-modelo-datos.md) §4) es
inconsistente y corrompe acentos y `ñ` en varios caminos.

Corrección: UTF-8 de extremo a extremo (`utf8mb4`/`NVARCHAR`, `mb_*`), con conversión a
Latin-1 **únicamente** en el punto de entrada a FPDF, encapsulada en un solo helper.

## 4. Mantenibilidad

### MEJ-05 · Eliminar el código muerto
**Impacto: medio-alto · Esfuerzo: bajo**

Aproximadamente el **40 % del repositorio no participa del producto**. Eliminarlo reduce
superficie de ataque, tiempo de comprensión y ruido en las búsquedas:

| A eliminar | Motivo | Referencia |
|---|---|---|
| `gate/class/cNeodoc.php` | De otro producto; no está en `construct.php` | — |
| `vendor/Facebook/`, `vendor/Google/` | Módulos desactivados y heredados; el autocargador de Facebook fue reparado, pero no se validó integración social | `manifest.php:28-30` |
| `vendor/Jodit/` | Desactivado | `manifest.php:31` |
| `valk/mu/v1.0/RedSocial.php`, `valk/endpoint.php` | Login social desactivado | — |
| `valk/mu/v1.0/Chat.php`, `valk/commands/wChat.php` | Sin interfaz | — |
| `valk/mu/v1.0/{Kratos,Odin,Watchdog,Test}.php` | Esqueletos vacíos o inertes | — |
| `valk/mu/cUploadHandler.php`, `valk/ro/rUploader.php`, `img/user/` | Subida no usada — **además vulnerable** | [SEC-02](08-seguridad.md) |
| `test.php`, `valk/test.php`, `valk/ro/rDebug.php` | Depuración expuesta | [SEC-12](08-seguridad.md) |
| `valk/gate.php` | Canal alternativo sin cliente | — |
| `valk/keys.php` | Huérfano: nunca surte efecto | [`01-arquitectura.md`](01-arquitectura.md) §6 |
| `valk/js/v1.0/{bootstrap*,jQuery.print*,jquery.fileupload}.js`, `valk/css/v1.0/bootstrap.css` | No se cargan | `Scripts.php`, `Styles.php` |
| `gate/lang/`, `valk/mu/cXLSXWriter.php` | i18n sin uso; exportación nunca invocada | — |
| Bloques comentados extensos (`WriteHTML`, `Signature` >6, registro) | Ruido | varios |

> ⚠️ Hacerlo **después** de versionar la base de datos (MEJ-02) y con el repositorio
> limpio, para poder revertir.

### MEJ-10 · Separar presentación de lógica
**Impacto: alto · Esfuerzo: alto**

Hoy `gate/omega/xUsuario.php` (666 líneas) mezcla consultas, reglas de negocio, HTML y
JavaScript en línea, en funciones globales sin retorno. Consecuencias: imposible de
testear, imposible de reutilizar, y el XSS de [SEC-08](08-seguridad.md) es estructural.

Ruta incremental sugerida (sin reescribir todo):
1. Extraer el HTML a archivos de plantilla con auto-escapado.
2. Convertir las funciones globales en métodos de clases controladoras.
3. Mover las reglas de negocio a servicios independientes de la petición.

### MEJ-11 · Devolver JSON en lugar de fragmentos HTML
**Impacto: medio · Esfuerzo: alto**

El contrato actual (HTML por AJAX) impide reutilizar la lógica desde una app móvil,
una integración con universidades o pruebas automatizadas. Migrar endpoint a endpoint a
JSON con renderizado en cliente permitiría además versionar el contrato.

### MEJ-12 · Introducir pruebas automatizadas
**Impacto: alto · Esfuerzo: alto**

> Estado al 2026-12-01: avance parcial. `tests/` contiene suites HTTP funcionales (89),
> de autorización (23), de seguridad (39), de concurrencia y la regresión SQL de la
> migración, que corren contra el laboratorio Docker. Faltan pruebas unitarias y su
> ejecución automática (ver MEJ-14).

Originalmente no existía ningún test en el repositorio y cualquier cambio se validaba a mano.

Orden sugerido por relación valor/esfuerzo:
1. Pruebas de humo HTTP sobre los flujos críticos (login, ver ficha, generar certificado).
2. Pruebas de la capa de datos contra una base de pruebas.
3. Pruebas unitarias de utilidades puras (`FormatearFecha`, `ArrayToXml`, `DecodePost`) —
   son las más fáciles y ya tienen contratos claros.
4. Pruebas de regresión de seguridad: verificar que cada función del catálogo
   [`07-catalogo-endpoints.md`](07-catalogo-endpoints.md) devuelve 403 sin la sesión adecuada.

## 5. Rendimiento

### MEJ-13 · Reducir el coste por petición
**Impacto: medio · Esfuerzo: medio**

| Problema | Ubicación | Propuesta |
|---|---|---|
| Una conexión TCP nueva a SQL Server **por consulta** | `SqlServer.php:38,63` | Reutilizar la conexión durante la petición; evaluar *connection pooling* |
| Cada petición incluye y parsea **los 9 controladores completos** | `gatekeeper.php:12-31` | Cargar solo el archivo que contiene la función solicitada |
| `Wiss::__construct` vuelve a hacer `require` del preloader completo | `Wiss.php:30` | Reutilizar la configuración ya cargada |
| `encrypt_decrypt()` recarga el preloader **en cada llamada** | `tEncode.php:178` | Leer las claves de configuración ya cargada |
| El PDF descarga el logo y la firma **por HTTP desde el propio servidor** | `cCertificado.php:14,62` | Usar rutas del sistema de archivos |
| `LoadResultadosPaginado` + `LoadPaginacion` = **2 consultas pesadas** por página | `xUsuario.php` | Devolver el total junto con la página (`COUNT(*) OVER()`) |
| Sin caché de catálogos (universidades, sedes, carreras, vacunas se consultan en cada render) | `xSede.php`, `xCarrera.php`, … | Cachear en sesión (el mecanismo `SetSesionCache` ya existe) |
| `cache/` sin invalidación automática | `scripts.php`, `styles.php` | Nombrar los archivos por *hash* del contenido |

## 6. Operación

### MEJ-14 · Establecer un proceso de despliegue
**Impacto: medio · Esfuerzo: medio**

No hay entorno de pruebas declarado, ni script de despliegue, ni forma de revertir.
El cambio de entorno se hace **editando `manifest.php` a mano**, con riesgo de publicar
con `Entorno_Developer = 1`.

Propuesta: configuración por variables de entorno; script de despliegue idempotente
(copiar → crear directorios → limpiar caché → verificar salud); un entorno de pruebas
espejo; y un `git tag` por versión publicada.

### Observabilidad mínima

| Falta | Propuesta |
|---|---|
| Log estructurado | Sustituir `Log2()` (texto plano en la raíz web) por logs con nivel, fuera del document root |
| Auditoría de accesos | Conectar `Morty` (ya implementado) — ver [SEC-21](08-seguridad.md) |
| Health check | Endpoint `/health` que verifique BD, escritura en `out/` y espacio en disco |
| Alertas | Notificación ante errores de BD o fallos de generación de PDF |
| Métricas de negocio | Certificados emitidos por día, alumnos activos, universidades con actividad |

## 7. Experiencia de usuario y accesibilidad

### MEJ-15 · Mejoras de UX/A11y
**Impacto: medio · Esfuerzo: medio**

| Observación | Ubicación |
|---|---|
| Acciones destructivas sin confirmación (ver MEJ-04) | `jx*.js` |
| Sin retroalimentación ante error de red (el *spinner* queda girando) | `valk.watchdog.js` |
| Elementos interactivos construidos con `<div onclick>` en vez de `<button>`: no accesibles por teclado ni por lectores de pantalla | ubicuo en `gate/omega/` |
| Íconos sin texto alternativo; solo atributo `title` | `gate/omega/` |
| El estado de los filtros vive en atributos `data-*` del DOM: se pierde al recargar y no es compartible por URL | `xDashboard.php` |
| Sin indicación de progreso en la generación de certificados masivos | `jxCertificado.js` |
| Mensajes de error de login revelan si la cuenta existe | ver [SEC-15](08-seguridad.md) |
| Sin diseño adaptable declarado más allá del `viewport`; el panel de administración usa una grilla ancha | `gate/css/` |
| Textos de términos y condiciones en inglés y con `[forum-name]` | `valk/ro/rValk.php` |

## 8. Hoja de ruta sugerida

```mermaid
gantt
    title Hoja de ruta propuesta
    dateFormat YYYY-MM-DD
    axisFormat %b

    section 🚨 Contención
    Fase 0 seguridad (doc 08)            :crit, f0, 2026-09-15, 7d
    MEJ-02 Versionar la base de datos    :crit, m2, 2026-09-15, 21d

    section 🔴 Críticas
    Fase 1 seguridad (autorización, TLS) :crit, f1, after f0, 30d
    MEJ-03 Reparar recuperación de clave :m3, after f1, 14d
    MEJ-04 Confirmación de borrados      :m4, after f0, 3d

    section 🟠 Altas
    Fase 2 seguridad (XSS, CSRF, hashes) :f2, after f1, 45d
    MEJ-05 Eliminar código muerto        :m5, after f1, 10d
    MEJ-08 Corregir defectos listados    :m8, after m5, 20d
    MEJ-06 Transacciones                 :m6, after m8, 15d
    MEJ-07 Manejo de errores             :m7, after m5, 10d

    section 🟡 Estructurales
    MEJ-01 PHP 8.5 completado              :done, m1, 2026-10-29, 1d
    MEJ-12 Pruebas automatizadas         :m12, after m8, 60d
    MEJ-09 Unificar UTF-8                :m9, after m1, 20d
    MEJ-13 Rendimiento                   :m13, after m1, 20d
    MEJ-14 Despliegue y observabilidad   :m14, after m1, 30d

    section 🔵 Evolución
    MEJ-10 Separar vista de lógica       :m10, after m12, 90d
    MEJ-11 API JSON                      :m11, after m10, 60d
    MEJ-15 UX y accesibilidad            :m15, after m10, 45d
```

> ⚠️ Las fechas son **relativas y orientativas**: representan orden y magnitud, no un
> compromiso de calendario. Lo único que no admite postergación es la **Fase 0** y
> **MEJ-02** (versionar la base de datos), que pueden ejecutarse en paralelo.

## 9. Decisión de fondo: ¿mantener o reescribir?

| Criterio | Mantener y corregir | Reescribir |
|---|---|---|
| Costo inicial | Bajo | Alto |
| Riesgo de regresión funcional | Bajo | Alto (la lógica está en los procedimientos, no en el PHP) |
| Tiempo hasta un sistema seguro | Semanas (Fases 0–1) | Meses |
| Sostenibilidad a 5 años | Baja (framework propietario sin comunidad) | Alta |
| Facilidad para incorporar personal | Muy baja | Alta |

**Recomendación:** ejecutar **primero** la contención y las Fases 0–1 de seguridad y
MEJ-02 sobre el sistema actual — son inaplazables y de bajo costo. Con el sistema estable
y la base de datos versionada, evaluar la reescritura de la **capa PHP** (manteniendo el
esquema y los procedimientos almacenados, que son el activo real) sobre un framework con
soporte. Los procedimientos almacenados permiten migrar la aplicación **sin tocar los
datos ni la lógica de negocio**, lo que hace la reescritura mucho menos arriesgada de lo habitual.

## 10. Hallazgos de la puesta en producción de Valk 1.1 (diciembre 2026)

Observaciones del despliegue en SmarterASP y de la revisión de la sección de
administración en producción del 2026-12-01. Complementan las secciones anteriores;
donde un punto amplía uno existente, se indica la referencia.

### Resumen priorizado

| ID | Mejora | Impacto | Esfuerzo | Prioridad |
|---|---|---|---|---|
| MEJ-16 | Permisos de escritura en `out/` y `log/`, y salud de la emisión | Alto | Bajo (depende de soporte) | 🔴 |
| MEJ-17 | HTTPS sin costo | Alto | Bajo | 🔴 |
| MEJ-18 | Secretos y credenciales operativas | Alto | Bajo | 🔴 |
| MEJ-19 | Respaldos y artefactos dentro de la raíz web | Medio-alto | Muy bajo | 🟠 |
| MEJ-20 | Rendimiento de "Ver alumnos" | Medio-alto | Medio | 🟠 |
| MEJ-21 | Paginación de resultados | Medio | Bajo | 🟠 |
| MEJ-22 | Limpieza y normalización de catálogos | Medio | Medio (requiere decisión del cliente) | 🟠 |
| MEJ-23 | Registro de errores consultable | Medio | Bajo-medio | 🟠 |
| MEJ-24 | Despliegue reproducible por lista de archivos | Medio | Medio | 🟡 |
| MEJ-25 | Experiencia en administración y emisión | Medio | Bajo | 🟡 |
| MEJ-26 | Limpieza de documentos `Failed` y métricas de emisión | Bajo-medio | Bajo | 🟡 |
| MEJ-27 | Coherencia del laboratorio local | Bajo | Muy bajo | 🔵 |

### MEJ-16 · Permisos de escritura en `out/` y `log/`, y salud de la emisión
**Impacto: alto · Esfuerzo: bajo, depende de soporte del hosting**

Tras recrear `out/` y `log/` por FTP y por el administrador de archivos, PHP perdió la
escritura en ambas. El panel de SmarterASP no expone permisos por carpeta y el cambio
de ACL debe pedirse a soporte. Entre el despliegue y la corrección quedaron 461 emisiones
en `Failed`.

- La emisión ya no depende de esa escritura (ver
  [validación previa](valk-1.1/validacion-previa.md), sección "Emisión sin escritura en
  `out/`"). Pero un PDF no persistido solo se puede descargar en la sesión que lo generó.
- Acciones: confirmar con soporte el permiso Modify de la identidad del sitio sobre
  `out/` y `log/`. Documentar en la guía de despliegue que **no se deben recrear esas
  carpetas**. Agregar al health check de "Observabilidad mínima" una prueba de escritura
  y renombrado en `out/` y una alerta si las emisiones `Failed` superan un umbral.

### MEJ-17 · HTTPS sin costo
**Impacto: alto · Esfuerzo: bajo**

El sitio solo responde por HTTP: el puerto 443 rechaza la conexión. Las credenciales y la
cookie de sesión viajan sin cifrar. Chrome, con "Usar siempre conexiones seguras",
bloquea la navegación hasta que el usuario acepta un aviso. El certificado gratuito de
SmarterASP ya está ocupado y el cliente no quiere comprar uno.

- Alternativa sin costo: poner el dominio detrás de un proxy con TLS gratuito (por
  ejemplo, el plan gratuito de Cloudflare) y forzar HTTPS. Requiere cambiar los DNS y
  validar el modo de cifrado hacia el origen.
- Después, agregar `Secure` a la cookie de sesión y activar HSTS. Relacionado con
  [`08-seguridad.md`](08-seguridad.md).

### MEJ-18 · Secretos y credenciales operativas
**Impacto: alto · Esfuerzo: bajo**

- `data/credenciales.txt` guarda en texto plano las contraseñas del panel, el FTP, la base
  de datos y el administrador. Moverlas a un gestor de contraseñas y eliminar el archivo.
- Rotar la contraseña de SQL, que sigue en el historial de git (`Steins.php` anterior),
  y la del administrador.
- `VALK_OPENSSL_KEY` y `VALK_OPENSSL_IV` no están definidas en producción. Hoy solo
  afectan flujos inactivos (`endpoint.php`, login social), pero hay que definirlas o
  retirar esos flujos (MEJ-05).
- La cuenta de aplicación es `db_owner`. Crear un usuario de menor privilegio con
  `EXECUTE` sobre los procedimientos (pendiente desde el ensayo).

### MEJ-19 · Respaldos y artefactos dentro de la raíz web
**Impacto: medio-alto · Esfuerzo: muy bajo**

En `appcertificados/` quedan `backup/` (código anterior con secretos embebidos y
`backup/out` con 26.431 PDF históricos), `out2/` (944 PDF), `valk-1.1-php-candidata-out.zip`
y `backup/backup_20261130.zip`. Hoy no se pueden descargar porque `web.config` envía todo
a `index.php`, pero un cambio de reglas los expondría. Moverlos fuera de la raíz pública o
a almacenamiento privado, y definir qué hacer con los PDF históricos.

### MEJ-20 · Rendimiento de "Ver alumnos"
**Impacto: medio-alto · Esfuerzo: medio**

"Ver alumnos" sin filtros consulta más de 100.000 registros y tarda entre 6 y 15 segundos.
Mientras tanto la pantalla queda en gris y sin indicador.

- Exigir al menos un filtro, o mostrar por defecto solo los registros recientes.
- Paginar en el servidor y devolver el total en la misma consulta (`COUNT(*) OVER()`,
  ver MEJ-13).
- Resuelto en laboratorio el 2026-12-24, pendiente de publicar: [`reporte-rendimiento-2026-12-24.md`](reporte-rendimiento-2026-12-24.md).
- Medición y prioridades en [`rendimiento-busquedas.md`](rendimiento-busquedas.md) (2026-12-08).
- Revisar los índices que usan los procedimientos de búsqueda por nombre, RUT,
  universidad y fecha.

### MEJ-21 · Paginación de resultados
**Impacto: medio · Esfuerzo: bajo**

Con muchos registros, la paginación de alumnos dibuja miles de enlaces y ocupa media
pantalla. Mostrar una ventana acotada (`1 … 4 5 6 … 1046`), un selector de página y el
total de registros.

### MEJ-22 · Limpieza y normalización de catálogos
**Impacto: medio · Esfuerzo: medio, requiere decisión del cliente**

Hay entradas duplicadas o casi duplicadas en universidades y carreras, por ejemplo
`AIEP` (dos), `UNAB` (dos, una sin usos), `ALISERVICE` (dos), `MUNICIPALIDAD DE PIRQUE`
(dos), `SAN BERNARDO` (dos), `LICEO LUIS HUMBERTO ACOSTA GAY` (dos),
`Universidad San Sebastian` / `Universidad San Sebastián`, `Universidad de Las Américas`
en variantes y `ASISTENTE DE ENFERMERIA` (dos carreras). También hay varias instituciones
y sedes con cero usos.

- Acordar con el cliente un listado de fusiones y bajas.
- Ejecutarlo como migración versionada, con respaldo y prueba previa en el laboratorio:
  reasignar usuarios y sedes, y luego eliminar.
- Agregar validación de nombre único (sin distinguir mayúsculas ni acentos) al crear o
  editar catálogos.

### MEJ-23 · Registro de errores consultable
**Impacto: medio · Esfuerzo: bajo-medio**

El gatekeeper registra ahora con `error_log` cada excepción y muestra el detalle solo al
administrador. Aun así, el log depende de la escritura en `log/` (MEJ-16), de la ruta
absoluta en `.user.ini` y de que alguien lo revise por FTP.

- Registrar las fallas de emisión en una tabla SQL, con acción, actor, documento, clase
  de error y fecha, sin datos clínicos.
- Mostrar en administración un panel con las últimas fallas.
- Dejar documentado el valor de `error_log` del hosting
  (`h:\root\home\altotabancura-001\www\appcertificados\log\php_errors.log`).

### MEJ-24 · Despliegue reproducible por lista de archivos
**Impacto: medio · Esfuerzo: medio** · Amplía MEJ-14

El despliegue se hizo por FTP manual, carpeta a carpeta, y hubo que comparar archivo por
archivo para saber qué había en el servidor.

- Generar en cada versión un manifiesto con ruta y SHA-256 de cada archivo publicable.
- Crear un script que compare el manifiesto con el servidor (solo lectura) y suba
  únicamente los archivos que difieren, guardando antes una copia de los reemplazados.
- Etiquetar en git cada versión publicada y hacer commit de todo lo desplegado. A la
  fecha, la externalización de configuración y el bundle con CSRF están en producción
  pero sin commit.

### MEJ-25 · Experiencia en administración y emisión
**Impacto: medio · Esfuerzo: bajo**

| Observación | Propuesta |
|---|---|
| Carreras, Sedes y Vacunas cargan uno o dos segundos después que Docentes y Universidades; mientras tanto se ven vacías | Mostrar un indicador de carga por sección |
| En resultados, el botón "Descargar certificados" aparece solo al marcar una casilla | Agregar un botón PDF por fila y un texto de ayuda |
| La generación no indica progreso ni éxito; el PDF se descarga sin aviso | Mostrar estado de "generando" y confirmación, y en caso de error, un mensaje comprensible (MEJ-07) |
| `jxCertificado.js` escribe la URL del PDF en la consola y llama a `revokeObjectURL` sobre una URL que no es un *blob* | Quitar el `console.log` y la revocación innecesaria |
| La edición en línea guarda con un ícono ✓ muy cercano al de cancelar | Botones con texto ("Guardar", "Cancelar") y confirmación en borrados (MEJ-04) |

### MEJ-26 · Limpieza de documentos `Failed` y métricas de emisión
**Impacto: bajo-medio · Esfuerzo: bajo**

`ValkCertificateDocument` acumuló 461 registros `Failed` del 2026-12-01. No afectan el
servicio, pero ensucian la auditoría. Definir una retención (por ejemplo, archivar los
`Failed` de más de 30 días) y una consulta de métricas por día y estado (`Ready`,
`Failed`, `Pending`) para el health check.

### MEJ-27 · Coherencia del laboratorio local
**Impacto: bajo · Esfuerzo: muy bajo**

El `.env` declara `APP_HTTP_PORT=18080` y `APP_BASE_URL=http://127.0.0.1:18080/`, pero el
contenedor publica en `18081`. Además, `8080` lo ocupa otro proyecto. Las suites fallan
salvo que se pase `APP_BASE_URL=http://127.0.0.1:18081/`. Alinear `.env` y
`docs/entorno-local.md`, y hacer que los scripts de prueba detecten el puerto con
`docker compose port web 80`.
