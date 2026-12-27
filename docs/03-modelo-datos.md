# 03 · Modelo de datos

El esquema vive en `database/`: `baseline/` tiene la base original y `migrations/` los cambios posteriores. Producción tiene aplicadas las tres migraciones. Ver [database/README.md](../database/README.md).

```mermaid
erDiagram
    UNIVERSIDAD ||--o{ SEDE : tiene
    SEDE ||--o{ USUARIO : agrupa
    CARRERA ||--o{ USUARIO : cursa
    USUARIOTIPO ||--o{ USUARIO : define
    USUARIO ||--o{ USUARIOVACUNA : recibe
    VACUNA ||--o{ USUARIOVACUNA : registra
    USUARIO ||--o{ CERTIFICADO : emite
    USUARIO ||--o{ VALKCERTIFICATEDOCUMENT : solicita
    VALKCERTIFICATEDOCUMENT ||--o{ VALKCERTIFICATEDOCUMENTUSER : incluye
    USUARIO ||--o{ VALKCERTIFICATEDOCUMENTUSER : figura
```

| Tabla | Contenido |
|---|---|
| `Estado` | 1 Publicado, 2 Eliminado, 3 Removido |
| `UsuarioTipo` | 1 Alumno, 2 Docente, 3 Administrador |
| `Usuario` | Alumnos, docentes y administradores. `FechaNacimiento` es texto; `Password` es SHA-1 |
| `Universidad`, `Sede`, `Carrera` | Catálogos. No hay relación directa entre carrera y sede |
| `Vacuna` | Vacuna y lote (`Folio`) |
| `UsuarioVacuna` | Dosis. No tiene clave primaria |
| `Certificado` | Una fila por alumno y emisión |
| `ValkCertificateDocument` | Documento emitido: identificador público, tipo, autor y estado `Pending`, `Ready` o `Failed` |
| `ValkCertificateDocumentUser` | Alumnos incluidos en el documento |

`Estado` clasifica además a las tablas de catálogos y usuarios. `sysdiagrams` pertenece a SQL Server. La universidad de un usuario se obtiene por su sede.

## Procedimientos que usa la aplicación

| Área | Procedimientos |
|---|---|
| Ingreso | `spRec_Usuario_Autentificar` |
| Alumnos y docentes | `spSel_Usuario_Paginado`, `spSel_Usuario_Total`, `spSel_Usuario`, `spSel_Usuario_Rut`, `spSel_Usuario_Certificado`, `spSel_Docente`, `spIns_Usuario`, `spDel_Usuario` |
| Dosis | `spSel_Usuario_Vacunas`, `spSel_VacunaUltima`, `spIns_UsuarioVacuna`, `spDel_UsuarioVacuna` |
| Catálogos | `spSel_*`, `spIns_*` y `spDel_*` de Universidad, Sede, Carrera y Vacuna, más `spSel_UniversidadSedes`, `spSel_CarreraBySede` y `spSel_SedeByCarrera` |
| Certificados | `spValk11_AutorizarUsuarios`, `spValk11_CertificadoIniciar`, `spValk11_CertificadoCompletar`, `spValk11_CertificadoFallar`, `spValk11_CertificadoDescargar`, `spSel_Usuario_CertificadoTabla` |

El framework nombra otros procedimientos que no existen en la base, como los de permisos, recuperación de contraseña y registro de actividad.

## Comportamientos que conviene conocer

- `spIns_Usuario` crea y edita alumnos y docentes, pero **no administradores**: esas cuentas se crean por SQL.
- Al editar un alumno, el usuario y la contraseña se calculan con el RUT que tenía **antes** de guardar. Si se corrige el RUT, hay que guardar la ficha dos veces para que el ingreso use el nuevo.
- `spIns_UsuarioVacuna` con Id `0` inserta de inmediato una dosis «SIN INFORMACIÓN» con la fecha de hoy. La interfaz la completa después.
- La búsqueda exige todas las palabras, cada una en nombre, apellido o RUT, sin distinguir mayúsculas ni tildes. Cada alumno aparece una vez.
- El administrador ve alumnos publicados y eliminados; alumno y docente, solo publicados.

## Índices agregados

`IX_Usuario_Rut`, `IX_Usuario_Filtros`, `IX_Usuario_Listado`, `IX_UsuarioVacuna_IdUsuarioVacuna`, `IX_UsuarioVacuna_IdVacuna` e `IX_UsuarioVacuna_Fecha` sostienen la búsqueda, los conteos y la edición de dosis.

## Versión instalada

```sql
SELECT name, value FROM sys.extended_properties WHERE class = 0 AND name LIKE N'AVX.%';
```

Debe mostrar `AVX.Rendimiento.Version` = `003` y `AVX.Valk11.CertificateAuthorization.SchemaVersion` = `1.1.0-certificate-authorization.1`.
