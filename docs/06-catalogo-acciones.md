# 06 · Catálogo de acciones

Todas se piden con `POST /g`. La fuente es `gate/actions.php`: lo que no está registrado responde 404. El protocolo y los códigos de respuesta están en [Arquitectura](01-arquitectura.md#una-petición-a-g).

## Llamar una acción sin el navegador

Solo en el laboratorio. `rawdata` es Base64 de la cadena codificada en URL:

```bash
php -r 'echo base64_encode(rawurlencode("<njong>valk<alvax>LoadFooter<njong>init<alvax>1<njong>load<alvax>dashboard<njong>idload<alvax>1"));'
```

Las acciones con CSRF necesitan la cookie de sesión y la cabecera `X-Valk-CSRF-Token`. El valor inicial está en `<meta name="valk-csrf-token">` de la portada y se renueva con cada respuesta. `tests/lib/valk-http.sh` ya lo resuelve.

## Acciones

«Quién» indica los perfiles admitidos. `GenerarCertificado` y `GenerarCertificadoTabla` comprueban además cada alumno pedido.

### `rLogin.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `Autentificar` | público | sí | `usuario`, `pass`, `redsocial` |
| `Registrar` | público | sí | `usuario`, `nombre`, `apellido`, `pass` |
| `RecoverPass` | público | sí | `usuario` |
| `RecoverPassPush` | público | sí | `pass` |
| `DeleteSesion` | cualquier sesión | sí |  |
| `HeartBeat` | cualquier sesión |  |  |

### `rValk.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `TerminosCondiciones` | público |  |  |

### `xAdmin.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `VistaAdmin` | admin |  |  |
| `LoadAdmin` | admin |  |  |

### `xCarrera.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `LoadSelectCarrera` | docente, admin |  |  |
| `LoadSelectCarreraBySede` | docente, admin |  | `idSede` |
| `LoadCarreraAdmin` | admin |  |  |
| `LoadCarreraForm` | admin |  |  |
| `CreateModifyCarrera` | admin | sí | `IdCarrera`, `Nombre` |
| `RemoveCarrera` | admin | sí | `IdCarrera` |

### `xCertificado.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `GenerarCertificado` | alumno, docente, admin | sí | `multiple` |
| `GenerarCertificadoTabla` | docente, admin | sí | `usuarios` |

### `xCore.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `LoadMidBlock` | público |  | `init` |
| `LoadHeader` | público |  | `init` |
| `LoadFooter` | público |  | `init` |
| `LoadCoreRecoverPass` | público |  |  |
| `LoadCoreRegistro` | público |  |  |
| `LoadWaitRecover` | público |  |  |

### `xDashboard.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `LoadSidebar` | docente, admin |  |  |
| `LoadFilterData` | docente, admin |  |  |

### `xSede.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `LoadSelectSede` | docente, admin |  |  |
| `LoadSelectSedeByCarrera` | docente, admin |  | `idCarrera` |
| `LoadSedeAdmin` | admin |  |  |
| `LoadSedeForm` | admin |  |  |
| `CreateModifySede` | admin | sí | `IdSede`, `IdUniversidad`, `Nombre` |
| `RemoveSede` | admin | sí | `IdSede` |

### `xUniversidad.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `LoadSelectUniversidad` | docente, admin |  |  |
| `LoadUniversidadAdmin` | admin |  |  |
| `LoadUniversidadForm` | admin |  |  |
| `CreateModifyUniversidad` | admin | sí | `IdUniversidad`, `Nombre` |
| `RemoveUniversidad` | admin | sí | `IdUniversidad` |

### `xUsuario.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `VistaAlumno` | alumno |  |  |
| `VistaDocente` | docente |  |  |
| `LoadTopbar` | docente, admin |  |  |
| `SedeGuiaDocente` | docente |  |  |
| `LoadResultados` | docente, admin |  | `busqueda`, `filtros` |
| `LoadResultadosPaginado` | docente, admin |  | `busqueda`, `iduniversidad`, `idsede`, `idcarrera`, `fechavacunadesde`, `fechavacunahasta`, `numeropagina`, `tamanopagina`, `orderby` |
| `LoadPaginacion` | docente, admin |  | `busqueda`, `iduniversidad`, `idsede`, `idcarrera`, `fechavacunadesde`, `fechavacunahasta`, `numeropagina`, `tamanopagina`, `orderby` |
| `LoadAlumnoForm` | admin |  |  |
| `LoadDocenteForm` | admin |  |  |
| `LoadDocenteAdmin` | admin |  |  |
| `LoadUsuario` | admin |  | `usuario` |
| `LoadDocente` | admin |  | `usuario` |
| `CreateModifyUsuario` | admin | sí | `IdUsuario`, `Nombres`, `Apellidos`, `Username`, `Rut`, `FechaNacimiento`, `IdCarrera`, `IdSede`, `Password`, `IdTipoUsuario` |
| `RemoveUsuario` | admin | sí | `IdUsuario` |
| `UserMessage` | admin |  | `action` |

### `xVacuna.php`

| Acción | Quién | CSRF | Parámetros obligatorios |
|---|---|:-:|---|
| `LoadVacunaAdmin` | admin |  |  |
| `LoadVacunaForm` | admin |  |  |
| `CreateModifyVacuna` | admin | sí | `IdVacuna`, `Vacuna`, `Lote` |
| `RemoveVacuna` | admin | sí | `IdVacuna` |
| `AddVaccine` | admin |  | `IdUsuario` |
| `UserVaccine` | admin | sí | `IdUsuarioVacuna`, `IdVacuna`, `IdUsuario`, `Numero`, `Fecha` |
| `DetachVaccine` | admin | sí | `IdUsuarioVacuna` |
