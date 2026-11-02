# Valk 1.1 · Etapa 0 — Caracterización y contratos

**Fecha:** 2026-11-02  
**Rama:** `codex/valk-1.1-stage0`  
**Base:** `qa` en `acb4ca2`  
**Alcance:** pruebas, inventario y documentación; ningún cambio al runtime de Valk o a producción.

## 1. Diagnóstico

Valk mantiene los casos de uso principales de Alto Tabancura en el laboratorio PHP 8.5: acceso de
alumnos, docentes y administradores, consulta paginada, generación, persistencia y descarga de
certificados. La línea base queda en **76 comprobaciones aprobadas**.

La compatibilidad funcional descansa, sin embargo, sobre contratos implícitos: nombres de funciones
globales, arreglos sin tipo, constantes, claves de sesión, HTML como respuesta y firmas de
procedimientos almacenados no versionados. Gatekeeper no distingue de manera efectiva acciones
públicas, autenticadas o administrativas. Esta ausencia de política es un defecto del núcleo, mientras
que la autorización sobre cada alumno o certificado corresponde a la aplicación y a sus procedures.

## 2. Evidencia de pruebas

### Ejecución inicial

`./tests/run.sh` aprobó las 72 verificaciones existentes, incluidas:

- PHP 8.5.12 y extensiones requeridas;
- portada y formulario de acceso;
- rechazo limpio de credenciales inválidas;
- tres alumnos ficticios con una, dos y tres vacunas;
- emisión registrada en SQL Server;
- descarga HTTP y contenido de los PDF;
- acceso administrativo y carga del panel.

### Cobertura agregada en esta etapa

Se agregó un fixture docente exclusivamente local y cuatro verificaciones:

1. autenticación del docente;
2. selección de la vista docente;
3. consulta paginada de alumnos;
4. ausencia de warnings PHP en esa respuesta.

La ejecución posterior aprobó las **76/76 comprobaciones**. Los registros de certificados creados por
la suite se eliminan al finalizar; las cuentas ficticias permanecen en la base local.

### Sondas controladas del dispatcher

| Sonda local | Resultado verificado | Interpretación |
|---|---|---|
| `LoadAdmin` sin cookie autenticada | `HTTP 200`, incluye el control “Nuevo Alumno” | La UI administrativa se puede despachar anónimamente. No prueba por sí sola autorización de cada procedure. |
| Acción inexistente | `HTTP 500`, cuerpo vacío | Gatekeeper no controla acciones desconocidas ni normaliza el error. |
| Sesión antes/después de login ficticio | mismo identificador | No existe regeneración al elevar la sesión. |
| Cookie en Docker | `HttpOnly`, `SameSite=Lax`, sin `Secure` bajo HTTP local | Los dos primeros atributos provienen de `docker/php/php-local.ini`, no del bootstrap de Valk. |

## 3. Contratos HTTP y de frontend

| Contrato | Consumidor | Forma actual | Preservar en Valk 1.1 |
|---|---|---|---|
| `GET /` y shortcuts | navegador | carcasa HTML | sí |
| `POST /g` | `valk.core.js` y `jx*.js` | único endpoint de acciones | sí, mediante adaptador controlado |
| `rawdata` | cliente Valk | Base64 de pares con delimitadores `<njong>`/`<alvax>` | sí durante 1.1 |
| `valk=<acción>` | Gatekeeper | nombre de función global | preservar el nombre, no el despacho indiscriminado |
| Fragmentos HTML | jQuery | texto/HTML insertado en el DOM | sí |
| URLs `/o/<archivo>` | descarga de certificados | archivo generado | preservar URL compatible sólo con control seguro |
| Shortcuts | Alphonse | `/<nombre>[/<id>]` | sí |
| Assets | Alphonse/caché | `/k`, `/valk`, `/gate`, `/res`, `/static` | sí |

Los tres nombres que aparecen literalmente en JavaScript pero no tienen handler cargado son
`ChangePass`, `LoadDashboard` y `LoadMenu`. Se consideran consumidores muertos o incompletos, no
contratos funcionales demostrados.

## 4. Contratos de sesión

Las claves se almacenan como `${Gate}_<nombre>`. El código consume:

- `idusuario`;
- `usuario`;
- `perfil` con `alumno`, `docente` o `admin`;
- `universidad`;
- `admin` como permiso adicional;
- `temp_idusuario`, `temp_usuario` y `temp_token` para recuperación;
- `Cache/usuario` y `Cache/permisos`.

Valk 1.1 debe conservar esas lecturas mientras introduce regeneración, expiración y políticas de
cookie. La existencia de `perfil=admin` y la clave `admin` no son equivalentes: hoy ambas participan
en decisiones distintas.

## 5. Contratos de módulos y configuración

### Convenciones preservadas

| Prefijo/ubicación | Contrato |
|---|---|
| `gate/class/cX.php` | clase de aplicación, normalmente `extends Wiss` |
| `gate/omega/xX.php` | funciones de acción y presentación cargadas siempre |
| `gate/alfa/aX.php` | archivo cargado sólo cuando `Sesion('admin')` es verdadero |
| `gate/js/jxX.js` | cliente del módulo |
| `gate/css/sxX.css` | estilos del módulo |
| `valk/commands/wX.php` | trait de fachada de Wiss |
| `valk/mu/v1.0/X.php` | servicio con constructor común y `Execute()` |
| `gate/construct.php` | lista y orden de módulos de aplicación |
| `Manifest`, `Var`, `Keys` | arreglos convertidos a constantes globales por `Params()` |

Módulos activos de Alto Tabancura: `Admin`, `Carrera`, `Core`, `Dashboard`, `Sede`,
`Universidad`, `Usuario`, `Vacuna` y `Certificado`.

### API pública de Wiss observada

- Núcleo: `Test`.
- Login: `Login`, `ValidaLogin`, `Recovery`, `ValidaMultiCuenta`, `LinkLogin`,
  `DatosRedSocial`, `DatosUsuario`, `BuscarUsuarios`, `ModUsuario`, `CrearUsuario`,
  `UltimosUsuarios`, `ValidarToken`, `CambiarClave`.
- Datos: `Query`.
- Chat: `Chat`, `Contactos`, `MensajesChat`, `AgregarChat`.
- Correo: `Mail`, `EnviarMail`.
- Recursos: `Scripts`, `Styles`, `Kirito`, `CleanCache`.
- Permisos: `Zeus`, `PermisosUsuario`.

`ModUsuario` y `CrearUsuario` tienen cuerpo vacío; su existencia sigue siendo parte de la superficie
PHP, pero no hay comportamiento que preservar.

## 6. Inventario de acciones Gatekeeper

Se encontraron **84 funciones globales únicas** en archivos cargados por Gatekeeper:

- 68 en `gate/omega`;
- 16 en `valk/ro`;
- 0 en el único archivo `gate/alfa/aUsuario.php`.

Gatekeeper pasa siempre un arreglo. Cuatro helpers no son invocables correctamente con esa firma:
`IniciarSesion`, `CrearCertificado`, `CrearCertificadoTabla` y `UniversidadSelectRework`. Las otras
80 funciones aceptan una entrada compatible, aunque varias fueron diseñadas como helpers internos.

El cliente contiene **62 nombres de acción literales**; tres no existen en servidor. La ausencia de
registro hace que también puedan intentarse funciones que el frontend nunca consume.

### Clasificación por intención funcional

| Clase pretendida | Acciones principales | Control efectivo actual |
|---|---|---|
| Pública | `LoadMidBlock`, `LoadPortada`, `LoadLogin`, `Autentificar`, pantallas de registro/recuperación, términos | ninguno central; algunas son realmente públicas |
| Autenticada | `VistaAlumno`, `VistaDocente`, `LoadSidebar`, resultados, selects, certificados, logout y heartbeat | comprobaciones parciales dentro de algunas funciones o procedures |
| Administrativa | `VistaAdmin`, `LoadAdmin`, formularios y CRUD de usuarios, vacunas, universidades, sedes y carreras | ninguna política central; las acciones viven en `omega` y siempre se cargan |
| Depuración/interna | `DatosSesion`, `CleanCache`, `WDTest`, helpers de formato y renderizado | se cargan junto con las acciones normales |

Esta tabla expresa la intención reconstruida. **Efectivamente, Gatekeeper considera pública toda
función global cargada y compatible con un argumento**, sin perjuicio de validaciones internas o de
la base de datos.

### Inventario completo agrupado

| Archivo | Funciones globales |
|---|---|
| `xAdmin.php` | `VistaAdmin`, `LoadAdmin` |
| `xCarrera.php` | `LoadSelectCarrera`, `LoadSelectCarreraAll`, `LoadSelectCarreraBySede`, `LoadCarreraAdmin`, `CarreraSelect`, `LoadCarreraForm`, `CreateModifyCarrera`, `RemoveCarrera` |
| `xCertificado.php` | `CrearCertificado`, `GenerarCertificado`, `CrearCertificadoTabla`, `GenerarCertificadoTabla` |
| `xCore.php` | `EstructuraBase`, `LoadMidBlock`, `LoadHeader`, `LoadFooter`, `EsAdmin`, `LoadCoreRegistro`, `LoadCoreRecoverPass`, `LoadWaitRecover` |
| `xDashboard.php` | `LoadFilterData`, `LoadSidebar`, `LoadRightCol`, `LoadPortada` |
| `xSede.php` | `LoadSelectSede`, `LoadSelectSedeAll`, `LoadSelectSedeByUniversidad`, `LoadSelectSedeByUniversidadRework`, `LoadSelectSedeByCarrera`, `SedeSelect`, `LoadSedeAdmin`, `LoadSedeForm`, `CreateModifySede`, `RemoveSede` |
| `xUniversidad.php` | `LoadSelectUniversidad`, `LoadSelectUniversidadAll`, `LoadUniversidadAdmin`, `LoadUniversidadForm`, `UniversidadSelect`, `UniversidadSelectRework`, `CreateModifyUniversidad`, `RemoveUniversidad` |
| `xUsuario.php` | `CheckFecha`, `VistaAlumno`, `VistaDocente`, `LoadTopbar`, `LoadResultados`, `LoadResultadosPaginado`, `LoadPaginacion`, `LoadAlumnoForm`, `LoadDocenteForm`, `LoadDocenteAdmin`, `LoadUsuario`, `LoadDocente`, `CreateModifyUsuario`, `RemoveUsuario`, `UserMessage` |
| `xVacuna.php` | `LoadVacunaAdmin`, `LoadVacunaForm`, `VacunaSelect`, `VacunasFormularioUsuario`, `AddVaccine`, `CreateModifyVacuna`, `RemoveVacuna`, `UserVaccine`, `DetachVaccine` |
| `rLogin.php` | `LoadLogin`, `Autentificar`, `IniciarSesion`, `LoadRegistro`, `Registrar`, `LoadRecoverPass`, `RecoverPass`, `WaitRecover`, `LoadRecoverPush`, `RecoverPassPush`, `DeleteSesion`, `HeartBeat` |
| `rDebug.php` | `DatosSesion`, `CleanCache` |
| `rValk.php` | `TerminosCondiciones` |
| `rWatchdog.php` | `WDTest` |

## 7. Contratos de datos

El contrato estable observable no es una tabla PHP, sino la combinación de:

1. nombre del procedimiento;
2. claves del arreglo de parámetros;
3. columnas y tipos que el PHP espera en el resultado;
4. efectos laterales esperados.

Los procedimientos activos relevantes incluyen autenticación/permisos, usuarios, universidades,
sedes, carreras, vacunas y certificados. Entre ellos: `spRec_Usuario_Autentificar`,
`spRec_Permiso_Permiso`, `spSel_Usuario_Paginado`, `spSel_Usuario_Total`,
`spSel_Usuario_Certificado`, `spSel_Usuario_Vacunas`, `spIns_Certificado`, `spIns_Usuario`,
`spIns_UsuarioVacuna` y sus operaciones de catálogos.

El repositorio no contiene sus definiciones. Por ello, una prueba PHP satisfactoria no demuestra que
la autorización resida o no en SQL Server. Antes de cambiar parámetros o resultados se requiere un
inventario de definitions y pruebas de contrato sobre una copia local.

## 8. Matriz funcional y cobertura

| Capacidad | Perfil | Evidencia automática | Estado |
|---|---|---|---|
| Portada y login | público | HTTP + HTML | cubierta |
| Rechazo de login | público | error esperado, sin warning | cubierta |
| Inicio de alumno | alumno | sesión + ficha | cubierta |
| Vacunas de 1/2/3 dosis | alumno | SQL + HTML | cubierta |
| Certificado individual | alumno | SQL + HTTP + PDF | cubierta |
| Inicio y vista docente | docente | sesión + HTML | cubierta en Etapa 0 |
| Consulta paginada | docente | SQL + HTML | cubierta en Etapa 0 |
| Inicio y panel | administrador | sesión + HTML | cubierta |
| CRUD administrativo | administrador | sólo lectura estática | pendiente |
| Certificados múltiples/tabla | docente/admin | lectura estática | pendiente |
| Aislamiento entre universidades | docente | depende de procedure | pendiente crítica |
| Autorización horizontal de certificados | todos | no existe prueba negativa | pendiente crítica |
| Recuperación de contraseña | público | flujo deshabilitado/inoperante | no soportada actualmente |
| Registro público/social | público | deshabilitado o incompleto | no soportado actualmente |
| CSRF, XSS, traversal, upload | seguridad | lectura estática | pendiente de Etapa 1 |
| Concurrencia y rendimiento | framework | sin benchmark | pendiente de Etapa 3 |

## 9. Riesgos de compatibilidad

### Decisiones requeridas antes de implementar Etapa 1

#### RC-01 · La política de cada acción no está expresada

- **Causa → evento → impacto:** las acciones viven en funciones globales sin metadatos → una política
  nueva puede clasificar incorrectamente una acción → bloqueo de un flujo legítimo o exposición de
  una operación administrativa.
- **Probabilidad / impacto:** alta / crítico.
- **Disparador:** primera tabla de registro que no tenga dueño funcional confirmado.
- **Opciones:** A) registro explícito por aplicación; B) inferir permisos por carpeta/prefijo.
- **Recomendación:** A; es auditable y no obliga a mover handlers.
- **Decisión:** pendiente de Álvaro Vargas.

#### RC-02 · La propiedad de un certificado requiere contexto de negocio

- **Causa → evento → impacto:** Valk sólo recibe identificadores → una restricción genérica no puede
  saber si un alumno, docente o administrador puede descargar ese documento → IDOR o regresión.
- **Probabilidad / impacto:** alta / crítico.
- **Disparador:** diseño de autorización de `GenerarCertificado` y `/o`.
- **Opciones:** A) política de framework más callback de aplicación; B) autorizar sólo en procedures;
  C) mantener acceso por nombre de archivo.
- **Recomendación:** A, verificando además el procedure; C no es aceptable.
- **Decisión:** pendiente de Álvaro Vargas y del responsable funcional de la clínica.

### Riesgos activos

| ID | Causa → evento → impacto | Prob. | Impacto | Disparador | Mitigación propuesta | Dueño |
|---|---|---|---|---|---|---|
| RC-03 | procedures no versionados → cambia un contrato no observado → regresión de datos o permisos | alta | crítico | primer cambio de parámetros/resultado | obtener definiciones y pruebas de contrato | pendiente |
| RC-04 | JavaScript asume respuestas HTML/200 → usar 401/403 sin adaptador → UI queda sin feedback | alta | mayor | primera denegación central | handler AJAX global compatible | Valk 1.1 |
| RC-05 | sesión conserva ID tras login → fijación → apropiación de sesión | alta | crítico | cualquier login | regeneración con prueba de continuidad | Valk 1.1 |
| RC-06 | `/o` es público y nombres son predecibles → tercero descarga PDF → exposición clínica | alta | crítico | certificado generado en host accesible | descarga mediada y autorizada | aplicación + Valk |
| RC-07 | cambios preexistentes en `qa` → mezcla accidental → commit no auditable | media | mayor | trabajo fuera del worktree | rama/worktree aislado y staging explícito | equipo |

## 10. Operaciones críticas del negocio

1. Autenticar y establecer perfil/sesión.
2. Aislar a un docente por universidad.
3. Consultar la identidad y vacunas de un alumno.
4. Generar el PDF con contenido y numeración esperados.
5. Registrar la emisión en SQL Server.
6. Entregar únicamente el archivo autorizado.
7. Administrar usuarios, vacunas y catálogos sin alterar contratos de procedures.

Los puntos 2 y 6 todavía no están demostrados mediante pruebas negativas.

## 11. Cierre de Etapa 0

La línea base funcional está verde y ahora incluye los tres perfiles. Los contratos públicos,
acciones, dependencias de sesión y riesgos están inventariados. No se modificó Valk.

La Etapa 1 no debe comenzar hasta decidir la forma del registro de acciones, la política sobre
certificados y el tratamiento de respuestas de autorización. La propuesta concreta está en
[propuesta-etapa-1.md](propuesta-etapa-1.md).
