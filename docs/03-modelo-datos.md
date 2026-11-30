---
doc: modelo-de-datos
lectura_previa: 01-arquitectura.md
fuente_autoritativa: ../database/baseline/
estado: verificado contra restauración local 2026-11-09
---

# 03 · Modelo de datos

El esquema original está versionado en `database/baseline/`. Este documento resume el modelo; los tipos, nulabilidad, defaults, claves e índices exactos se consultan en los SQL y en `database/baseline/manifest/`.

## Modelo verificado

```mermaid
erDiagram
    ESTADO ||--o{ UNIVERSIDAD : clasifica
    ESTADO ||--o{ SEDE : clasifica
    ESTADO ||--o{ CARRERA : clasifica
    ESTADO ||--o{ USUARIO : clasifica
    ESTADO ||--o{ VACUNA : clasifica
    UNIVERSIDAD ||--o{ SEDE : contiene
    SEDE ||--o{ USUARIO : agrupa
    CARRERA ||--o{ USUARIO : cursa
    USUARIOTIPO ||--o{ USUARIO : perfila
    USUARIO ||--o{ USUARIOVACUNA : recibe
    VACUNA ||--o{ USUARIOVACUNA : registra
    USUARIO ||--o{ CERTIFICADO : emite
```

| Tabla | Identidad/PK | Responsabilidad | Observación |
|---|---|---|---|
| `Estado` | PK `IdEstado`, sin identity | publicado/eliminado/removido | seed estructural |
| `Universidad` | identity/PK | institución | `Nombre`, `NombreLargo`, estado |
| `Sede` | identity/PK | sede de universidad | FK universidad/estado |
| `Carrera` | identity/PK | catálogo de carreras | no existe tabla puente Carrera–Sede |
| `UsuarioTipo` | identity/PK | Alumno/Docente/Administrador | seed estructural |
| `Usuario` | identity/PK | identidad, perfil y credencial | `FechaNacimiento` es `varchar(20)`; password SHA-1 queda materializado en `varchar(200)` |
| `Vacuna` | identity/PK | vacuna/lote | estado lógico |
| `UsuarioVacuna` | identity sin PK | dosis por alumno | no tiene PK/unique en el original; FKs a usuario/vacuna |
| `Certificado` | identity/PK | emisión histórica | FK nullable a usuario; hash, fecha y nombre de archivo |
| `sysdiagrams` | identity/PK + unique | soporte de diagramas SQL Server | no es dominio clínico |

## Relaciones y objetos

Hay 12 FKs confiables, 9 PK, una restricción única, 5 defaults y 3 índices no-clave: `IX_Usuario(Username)`, `IX-Usuario-TipoUsuario` y `IX_UsuarioVacuna(IdUsuario)`. No hay vistas, secuencias, UDT, sinónimos, checks originales ni triggers. La reconstrucción completa está en `database/README.md`.

## Valk 1.1

La migración añade `ValkCertificateDocument` y `ValkCertificateDocumentUser`, cinco procedimientos `spValk11_*`, restricciones e índices. No forman parte del baseline original. El estado A contiene sólo el modelo anterior; el estado B aplica `database/migrations/001_valk11_certificate_authorization.sql` encima.

## Datos

- Estructurales versionados: estados y perfiles.
- Ficticios versionados: dos universidades, sedes y carreras; docentes, alumnos, vacunas y dosis inventados.
- Históricos: permanecen sólo en respaldos/ambientes autorizados y no se incorporan a Git.

## Límites

La equivalencia fue demostrada contra la restauración local, no contra producción. Antes de desplegar debe comprobarse deriva de metadatos mediante una consulta read-only autorizada.
