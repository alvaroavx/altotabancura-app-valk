# Matriz de acciones de Alto Tabancura

**Fuente ejecutable:** `src/gate/actions.php`  
**Regla:** toda función no incluida queda denegada por defecto.

## Resumen

| Clasificación | Cantidad |
|---|---:|
| Pública | 11 |
| Autenticada sin perfil específico | 2 |
| Alumno | 1 |
| Docente | 1 |
| Docente o administrador | 12 |
| Alumno, docente o administrador | 1 |
| Administrador | 29 |
| **Total** | **57** |

## Registro completo

| Acción | Acceso | Perfiles | Método | CSRF | Parámetros requeridos |
|---|---|---|---|---|---|
| `LoadMidBlock` | público | — | POST | no | `init` |
| `LoadHeader` | público | — | POST | no | `init` |
| `LoadFooter` | público | — | POST | no | `init` |
| `Autentificar` | público | — | POST | sí | `usuario`, `pass`, `redsocial` |
| `Registrar` | público | — | POST | sí | `usuario`, `nombre`, `apellido`, `pass` |
| `RecoverPass` | público | — | POST | sí | `usuario` |
| `RecoverPassPush` | público | — | POST | sí | `pass` |
| `LoadCoreRecoverPass` | público | — | POST | no | — |
| `LoadCoreRegistro` | público | — | POST | no | — |
| `LoadWaitRecover` | público | — | POST | no | — |
| `TerminosCondiciones` | público | — | POST | no | — |
| `DeleteSesion` | autenticado | todos | POST | sí | — |
| `HeartBeat` | autenticado | todos | POST | no | — |
| `VistaAlumno` | autenticado | alumno | POST | no | — |
| `VistaDocente` | autenticado | docente | POST | no | — |
| `LoadTopbar` | autenticado | docente, admin | POST | no | — |
| `LoadSidebar` | autenticado | docente, admin | POST | no | — |
| `LoadFilterData` | autenticado | docente, admin | POST | no | — |
| `LoadResultados` | autenticado | docente, admin | POST | no | `busqueda`, `filtros` |
| `LoadResultadosPaginado` | autenticado | docente, admin | POST | no | búsqueda, filtros, paginación y orden |
| `LoadPaginacion` | autenticado | docente, admin | POST | no | búsqueda, filtros, paginación y orden |
| `LoadSelectCarrera` | autenticado | docente, admin | POST | no | — |
| `LoadSelectCarreraBySede` | autenticado | docente, admin | POST | no | `idSede` |
| `LoadSelectSede` | autenticado | docente, admin | POST | no | — |
| `LoadSelectSedeByCarrera` | autenticado | docente, admin | POST | no | `idCarrera` |
| `LoadSelectUniversidad` | autenticado | docente, admin | POST | no | — |
| `GenerarCertificado` | autenticado | alumno, docente, admin | POST | sí | `multiple` |
| `GenerarCertificadoTabla` | autenticado | docente, admin | POST | sí | `usuarios` |
| `VistaAdmin` | administrador | admin | POST | no | — |
| `LoadAdmin` | administrador | admin | POST | no | — |
| `LoadAlumnoForm` | administrador | admin | POST | no | — |
| `LoadDocenteForm` | administrador | admin | POST | no | — |
| `LoadDocenteAdmin` | administrador | admin | POST | no | — |
| `LoadUsuario` | administrador | admin | POST | no | `usuario` |
| `LoadDocente` | administrador | admin | POST | no | `usuario` |
| `CreateModifyUsuario` | administrador | admin | POST | sí | datos completos de usuario |
| `RemoveUsuario` | administrador | admin | POST | sí | `IdUsuario` |
| `UserMessage` | administrador | admin | POST | no | `action` |
| `LoadCarreraAdmin` | administrador | admin | POST | no | — |
| `LoadCarreraForm` | administrador | admin | POST | no | — |
| `CreateModifyCarrera` | administrador | admin | POST | sí | `IdCarrera`, `Nombre` |
| `RemoveCarrera` | administrador | admin | POST | sí | `IdCarrera` |
| `LoadSedeAdmin` | administrador | admin | POST | no | — |
| `LoadSedeForm` | administrador | admin | POST | no | — |
| `CreateModifySede` | administrador | admin | POST | sí | `IdSede`, `IdUniversidad`, `Nombre` |
| `RemoveSede` | administrador | admin | POST | sí | `IdSede` |
| `LoadUniversidadAdmin` | administrador | admin | POST | no | — |
| `LoadUniversidadForm` | administrador | admin | POST | no | — |
| `CreateModifyUniversidad` | administrador | admin | POST | sí | `IdUniversidad`, `Nombre` |
| `RemoveUniversidad` | administrador | admin | POST | sí | `IdUniversidad` |
| `LoadVacunaAdmin` | administrador | admin | POST | no | — |
| `LoadVacunaForm` | administrador | admin | POST | no | — |
| `CreateModifyVacuna` | administrador | admin | POST | sí | `IdVacuna`, `Vacuna`, `Lote` |
| `RemoveVacuna` | administrador | admin | POST | sí | `IdVacuna` |
| `AddVaccine` | administrador | admin | POST | no | `IdUsuario` |
| `UserVaccine` | administrador | admin | POST | sí | vacuna y usuario completos |
| `DetachVaccine` | administrador | admin | POST | sí | `IdUsuarioVacuna` |

## Funciones excluidas deliberadamente

- Helpers: `IniciarSesion`, `CrearCertificado`, `CrearCertificadoTabla`,
  `UniversidadSelectRework`.
- Depuración/internas: `DatosSesion`, `CleanCache`, `WDTest`.
- Nombres JavaScript sin handler PHP vigente: `ChangePass`, `LoadDashboard`, `LoadMenu`.

Las acciones de certificados están autenticadas, pero su autorización por alumno objetivo permanece
pendiente de D-05. El registro no debe interpretarse como aprobación de propiedad o alcance.
