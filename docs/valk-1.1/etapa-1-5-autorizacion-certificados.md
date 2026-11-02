# Valk 1.1 · Etapa 1.5: diseño de autorización de certificados

**Estado:** investigación y diseño; no implementado

**Base:** `codex/valk-1.1-stage1` (`d3782f7`)

**Rama documental:** `codex/valk-1.1-stage1-5`

**Fecha de evidencia:** 2026-11-02

## 1. Resultado ejecutivo

El control por perfil de Etapa 1 impide invocar acciones de otro rol, pero no comprueba que el alumno
solicitado pertenezca al actor. La brecha atraviesa cuatro fronteras:

1. el filtro de universidad del docente vive en el navegador y puede alterarse;
2. generación y tabla aceptan identificadores enviados por el cliente;
3. los procedures de certificado reciben el objetivo, no el actor;
4. `/o/<archivo>` entrega el PDF por nombre, sin sesión ni relación con su propietario.

La solución mínima correcta es conservar Gatekeeper y su campo `authorizer`, agregar una política de
certificados propia de Alto Tabancura, consultar SQL con actor y objetivo, y hacer que Valk medie todas
las descargas. No se recomienda usar el nombre físico como identidad ni agregar enlaces firmados hasta
que la institución confirme que existe un caso de compartición anónima.

## 2. Alcance y regla de evidencia

- **Verificado:** observado directamente en PHP o en metadatos, agregados y definiciones de procedures
  del SQL Server local.
- **Inferido:** intención consistente entre UI, documentación y modelo, pero no ratificada por la
  institución.
- **Recomendado:** arquitectura propuesta; no está implementada ni aprobada como regla funcional.

No se extrajeron nombres, RUT, correos, contenidos de certificados ni credenciales. Los agregados SQL
provienen de la copia local y pueden no representar el estado actual de producción. Una consulta
adicional de definitions fue impedida por el límite temporal de herramientas; las conclusiones críticas
se sustentan en las definitions ya leídas de autenticación, listado, ficha, vacunas, tabla e inserción.

## 3. Hechos comprobados

### 3.1 Relaciones de datos

```mermaid
erDiagram
    UNIVERSIDAD ||--o{ SEDE : contiene
    SEDE ||--o{ USUARIO : asigna
    USUARIOTIPO ||--o{ USUARIO : clasifica
    USUARIO ||--o{ USUARIOVACUNA : recibe
    USUARIO ||--o{ CERTIFICADO : figura_en

    USUARIO {
        int IdUsuario PK
        int IdSede FK
        int IdTipoUsuario FK
        int IdEstado FK
    }
    SEDE {
        int IdSede PK
        int IdUniversidad FK
    }
    CERTIFICADO {
        int IdCertificado PK
        int IdUsuario FK_nullable
        varchar Hash
        datetime FechaGenerado
        varchar URL
    }
```

- Alumno, docente y administrador comparten `Usuario`; todos llegan a una universidad por
  `Usuario.IdSede → Sede.IdUniversidad`.
- No existe una tabla específica que asigne múltiples universidades, sedes o carreras a un docente.
- Cambiar la sede del docente cambia implícitamente su universidad; no hay historial de alcance.
- `Certificado.IdUsuario` tiene FK a `Usuario`, pero permite `NULL`.
- `Certificado` sólo tiene índice por su PK. No hay índice en `IdUsuario` ni `URL`, y `URL` no es única.
- No hay trigger en `Usuario`, `Sede`, `Universidad`, `UsuarioVacuna` o `Certificado` que agregue
  autorización o auditoría.

Agregados no personales del snapshot local:

| Indicador | Resultado |
|---|---:|
| Filas de `Certificado` | 159.439 |
| Alumnos distintos referenciados | 51.941 |
| URLs distintas | 47.218 |
| Grupos de URL asociados a más de un alumno | 195 |
| Máximo de alumnos asociados a una misma URL | 1.136 |

Esto confirma que una URL puede representar un consolidado y que no puede asumirse una relación
archivo→un alumno. No se observó una entidad que represente el archivo tabla.

### 3.2 Autoridad obtenida en login

`spRec_Usuario_Autentificar` devuelve `IdUsuario`, `Username`, `IdTipoUsuario` e `IdUniversidad`, esta
última derivada de la sede. `IniciarSesion()` conserva:

- `idusuario`;
- `usuario`;
- `perfil`: alumno, docente o admin;
- `universidad`;
- actividad y token CSRF.

El perfil efectivo proviene de `IdTipoUsuario`. El sistema granular de `PERMISO` no aporta alcance de
certificados. El administrador también posee universidad en sesión, pero la UI no la usa como límite.

### 3.3 Restricciones efectivas de consulta

- `VistaAlumno` obtiene ficha y vacunas con `Sesion('idusuario')`: la navegación legítima sí usa al
  alumno autenticado.
- `LoadFilterData` inicializa la universidad del docente desde la sesión, pero la almacena en un
  atributo `data-*` del DOM.
- `LoadResultadosPaginado` reenvía `iduniversidad`, sede y carrera recibidos del navegador.
- `spSel_Usuario_Paginado` recibe el actor, pero sólo usa su tipo para escoger estados visibles. El
  filtro de universidad sigue siendo el parámetro solicitado; no se compara contra la universidad del
  actor.
- El administrador recibe filtro institucional vacío y una lista seleccionable de universidades.

### 3.4 Identidad, generación y almacenamiento

- El certificado lógico tiene `IdCertificado`, pero el cliente nunca descarga por ese ID.
- El código impreso es `md5(RUT)`: es determinístico por alumno, no identifica una emisión ni autoriza.
- Individual: `certificado<IdUsuario>.pdf`; una nueva emisión sobrescribe el archivo anterior.
- Consolidado: `consolidado<timestamp>.pdf`; dos solicitudes en el mismo segundo pueden colisionar.
- Tabla: `consolidado-tabla<timestamp>.pdf`; no llama `spIns_Certificado`.
- `APP_OUTPUT_DIR` permite sacar la salida de `src`; por defecto es `out/`.
- `CrearCertificado()` registra cada emisión antes de que `FPDF::Output()` escriba el archivo final.
- En múltiples, los registros se insertan uno por uno. Un fallo intermedio puede dejar emisiones
  parciales o registros sin archivo.

### 3.5 Descarga y compartición

Alphonse reconoce `/o/<nombre>.pdf`, resuelve el archivo dentro de `Root_Out` y ejecuta `readfile()`.
No consulta sesión, tabla `Certificado`, actor, universidad ni conjunto de alumnos.

No se encontró un caso documentado que exija compartir certificados sin sesión. La documentación de
negocio describe autoservicio del alumno y descarga por docentes/personal autenticado. La existencia
técnica de una URL pública no demuestra una necesidad institucional.

### 3.6 Administrador

La UI y la documentación existente presentan al administrador como personal de la clínica con CRUD y
consulta de todas las universidades. En el snapshot hay administradores activos asociados a una sede,
pero eso es consecuencia del modelo común `Usuario`, no prueba de alcance institucional. **Acceso global
es una hipótesis fuertemente sugerida, pendiente de ratificación.**

### 3.7 Reglas confirmadas y pendientes

| Regla | Clasificación | Fundamento |
|---|---|---|
| Toda acción de certificado exige sesión y perfil registrado | confirmada técnica | `actions.php` + Gatekeeper de Etapa 1 |
| La ficha inicial del alumno usa su `idusuario` de sesión | confirmada técnica | `VistaAlumno` |
| La universidad del actor se obtiene por su sede en login | confirmada técnica | `spRec_Usuario_Autentificar` |
| SQL no aplica autorización horizontal en ficha/vacunas/emisión | confirmada técnica | definitions locales de los procedures |
| `/o` no exige sesión | confirmada técnica | Alphonse actual |
| Alumno sólo puede operar sobre sí mismo | pendiente institucional, fuerte intención | autoservicio y flujo de UI |
| Docente abarca toda su universidad | pendiente institucional, fuerte intención | portada, filtros y documentación de negocio |
| Docente requiere además sede/carrera | desconocida | no existe relación explícita que lo demuestre |
| Administrador es global | pendiente crítica, fuerte intención | UI multiuniversidad y CRUD completo |
| Se permite compartir certificados sin sesión | desconocida; no documentada | sólo existe exposición técnica de URL |
| Históricos deben seguir descargables | desconocida | no hay política de retención/descarga documentada |

## 4. Diagrama del flujo actual

```mermaid
sequenceDiagram
    autonumber
    actor C as Cliente
    participant G as Gatekeeper
    participant A as Registro de acciones
    participant H as xCertificado
    participant DB as SQL Server
    participant FS as Root_Out
    participant R as Alphonse /o

    C->>G: POST /g + acción + IDs del navegador
    G->>A: perfil, método, CSRF
    A-->>G: permitido por perfil
    Note over G,H: No autorización por alumno objetivo
    G->>H: GenerarCertificado / Tabla
    H->>DB: ficha/vacunas por IdUsuario objetivo
    H->>DB: spIns_Certificado por alumno
    H->>FS: escribe nombre predecible
    H-->>C: URL /o/nombre.pdf
    C->>R: GET sin sesión obligatoria
    R->>FS: realpath + readfile
    FS-->>C: PDF
```

## 5. Matriz de autorización propuesta

Ninguna fila marcada **pendiente** debe implementarse antes de validación institucional.

| Operación | Perfil/actor | Recurso | Regla propuesta | Estado | Dependencia SQL | Caso legítimo y pruebas |
|---|---|---|---|---|---|---|
| Consulta de ficha | Alumno A | Alumno X | `A = X` | pendiente de ratificar | actor+objetivo+estado | propia 200; ajena 403; inexistente 404 |
| Consulta de ficha | Docente A | Alumno X | misma universidad activa | pendiente; falta granularidad | pertenencia por sede/universidad | alumno A 200; universidad B 403 |
| Consulta de ficha | Admin A | Alumno X | global | pendiente crítica | rol+estado | cualquier universidad 200 si se aprueba |
| Consulta de vacunas | Alumno A | Vacunas de X | `A = X` | pendiente de ratificar | vacunas vía objetivo autorizado | propias 200; ajenas 403 |
| Consulta de vacunas | Docente A | Vacunas de X | misma universidad activa | pendiente | pertenencia + vacunas | misma universidad 200; otra 403 |
| Consulta de vacunas | Admin A | Vacunas de X | global | pendiente crítica | rol+estado | acceso global positivo/negativo según decisión |
| Generación individual | Alumno A | Certificado de X | `A = X`; rechazar discrepancia | pendiente de ratificar | autorización + ficha + vacunas | propio genera; ajeno no crea fila/archivo |
| Generación individual | Docente A | Certificado de X | misma universidad activa | pendiente | autorización revalidada al registrar | autorizado genera; externo 403 |
| Generación individual | Admin A | Certificado de X | global | pendiente crítica | autorización revalidada | todas las universidades si se aprueba |
| Generación múltiple | Alumno A | Conjunto X[] | no permitida | pendiente | perfil | `multiple=1` devuelve 403 sin efectos |
| Generación múltiple | Docente A | Conjunto X[] | todos deben pertenecer; rechazo atómico | pendiente | autorización del conjunto en una consulta | conjunto A genera; mezcla A+B rechaza todo |
| Generación múltiple | Admin A | Conjunto X[] | global; todos existentes/activos | pendiente crítica | autorización masiva | válido genera; un ID inválido rechaza todo |
| Generación tabla | Alumno A | Conjunto X[] | no permitida | consistente con UI actual | perfil | 403 sin archivo |
| Generación tabla | Docente A | Conjunto X[] | todos misma universidad autorizada | pendiente | autorización masiva | A genera; A+B rechaza todo |
| Generación tabla | Admin A | Conjunto X[] | global | pendiente crítica | autorización masiva | válido genera; inválido no deja archivo |
| Registro de emisión | Cualquier actor | emisión+archivo+X[] | sólo servicio interno, actor persistido y revalidado | recomendado | procedure transaccional nuevo | no invocable por cliente; rollback del conjunto |
| Descarga existente | Alumno A | Archivo F | F contiene sólo A o concesión explícita | pendiente | archivo↔alumnos | propio 200; tercero 403 |
| Descarga existente | Docente A | Archivo F | todos los alumnos de F dentro de su alcance | pendiente | archivo↔alumnos+universidad | consolidado A 200; A+B 403 |
| Descarga existente | Admin A | Archivo F | global | pendiente crítica | archivo↔alumnos | histórico y nuevo según migración |
| Descarga existente | Anónimo | Archivo F | denegar por defecto | recomendado; confirmar compartición | ninguna o token aprobado | URL directa 401; token sólo si se aprueba |

Para evitar filtración por enumeración, un recurso inexistente o no visible puede responder `404`; una
acción autenticada sobre un objetivo conocido pero fuera de alcance puede responder `403`. La política
debe ser consistente y no revelar si existe un alumno a actores sin derecho de consulta.

## 6. Arquitectura recomendada

```mermaid
flowchart LR
    C[Cliente] -->|POST /g| G[Valk Gatekeeper]
    G --> R[Registro de acciones]
    R -->|authorizer| P[Política Alto Tabancura]
    P -->|actor + objetivos| Q[Procedures de alcance]
    Q --> DB[(SQL Server)]
    P -->|permitido y lista normalizada| H[Servicio de certificados]
    H --> T[Archivo temporal fuera de webroot]
    H --> E[Procedure de emisión transaccional]
    E --> DB
    H --> F[Archivo opaco Ready]
    C -->|GET /o/id-opaco| D[Valk descarga autorizada]
    D --> P
    P --> Q
    D --> F
```

### 6.1 Responsabilidad de Valk

- Mantener `authorizer` antes del handler y rechazo controlado.
- Entregar al autorizador la solicitud normalizada y contexto de sesión, sin reglas de universidad.
- Proveer una ruta genérica de descarga que:
  - exija autenticación salvo credencial explícita;
  - resuelva una identidad opaca, nunca una ruta física;
  - delegue autorización y resolución al gate;
  - aplique `Content-Type`, nombre de descarga y `readfile()` sólo tras autorización;
  - nunca acepte una ruta devuelta por el navegador.
- Permitir que Alto Tabancura registre un resolver de descargas, análogo a `actions.php`.

### 6.2 Responsabilidad de Alto Tabancura

- Implementar `CertificateAuthorizationPolicy` con reglas por perfil.
- Normalizar IDs: enteros positivos, sin duplicados, límite de cantidad y conjunto no vacío.
- Para alumno, comparar con `Sesion('idusuario')`; no confiar en el ID enviado.
- Para docente, usar la universidad derivada del actor en SQL; ignorar filtros como autoridad.
- Rechazar una lista completa si un elemento no está autorizado.
- Separar autorización de consulta, generación, registro y descarga.
- Registrar actor, archivo y alumnos incluidos.

### 6.3 Responsabilidad de SQL Server

Los procedures existentes no bastan como frontera porque ficha, vacunas, tabla e inserción reciben sólo
el objetivo. Se recomiendan procedures nuevos o versiones nuevas; no concatenar consultas ad hoc.

| Contrato conceptual | Propósito |
|---|---|
| `spAut_CertificadoObjetivo(actor, objetivo, operación)` | decisión única con perfil, estado y pertenencia calculados en servidor |
| `spAut_CertificadoConjunto(actor, ids, operación)` | validar todos los IDs y devolver conteos/objetivos autorizados en una consulta |
| `spSel_Usuario_PaginadoAutorizado(actor, filtros…)` | derivar universidad del docente; permitir filtros amplios sólo al admin aprobado |
| `spSel_CertificadoDatosAutorizados(actor, ids)` | recuperar snapshot de ficha/vacunas sólo después de validar alcance |
| `spIns_CertificadoEmision(actor, archivo, ids, tipo)` | registrar conjunto de forma transaccional y auditable |
| `spSel_CertificadoDescarga(actor, archivo)` | resolver si el actor puede descargar y devolver metadata, no ruta arbitraria |

Procedures existentes involucrados:

| Procedure actual | Uso | Limitación para autorización |
|---|---|---|
| `spRec_Usuario_Autentificar` | actor, rol y universidad de sesión | apropiado para login; no autoriza recursos posteriores |
| `spSel_Usuario` | listado heredado no paginado | recibe actor/filtros; debe acotarse o retirarse del flujo sensible |
| `spSel_Usuario_Paginado` | consulta de alumnos | no fuerza universidad del docente |
| `spSel_Usuario_Total` | total de paginación | debe usar exactamente el mismo alcance para evitar side channel |
| `spSel_Usuario_Certificado` | ficha para PDF | sólo recibe objetivo |
| `spSel_Usuario_Vacunas` | dosis para PDF | sólo recibe objetivo |
| `spSel_Usuario_CertificadoTabla` | filas de tabla | sólo recibe objetivo |
| `spIns_Certificado` | auditoría de emisión | no recibe actor, tipo de archivo ni conjunto transaccional |

Para listas grandes, una sola llamada basada en `STRING_SPLIT` con `TRY_CONVERT` o XML validado es más
simple que N consultas. Un TVP es más tipado, pero agrega un tipo SQL y adaptación adicional; evaluarlo
sólo si la medición lo justifica.

### 6.4 Identidad del archivo y consistencia

El esquema actual no representa adecuadamente un archivo consolidado o tabla. La opción durable mínima
es modelar:

- `CertificadoArchivo`: ID opaco, nombre interno aleatorio, tipo, actor creador, estado
  `Pending/Ready/Failed`, fecha y metadata;
- `CertificadoArchivoUsuario`: relación N:M entre archivo y alumnos;
- `Certificado`: conservar auditoría por alumno y vincularla al archivo y al actor.

El formato del PDF no cambia. El flujo recomendado es:

1. autorizar todo el conjunto sin efectos;
2. recuperar datos autorizados y renderizar a temporal;
3. insertar archivo/emisiones/mapeos en una transacción como `Pending`;
4. mover atómicamente el temporal al nombre interno;
5. marcar `Ready`; descarga sólo sirve `Ready`;
6. ante fallo, rollback cuando sea posible y compensación explícita de temporal/fila `Failed`.

`SqlServer::Ejecutar()` abre una conexión por procedure y no expone transacciones a PHP. Por ello, la
atomicidad de las filas debe vivir dentro de un procedure. La coordinación archivo-BD requiere estados
y compensación; no existe una transacción distribuida con el filesystem.

## 7. Alternativas evaluadas

| Alternativa | Seguridad | Compatibilidad | Complejidad | Rendimiento | Evaluación |
|---|---|---|---|---|---|
| Sólo autorizador PHP previo | mejora generación, no protege bypass SQL ni descarga | alta | baja | buena | contención útil, insuficiente como solución completa |
| Procedures actor+objetivo | defensa fuerte y consultas consistentes | media-alta | media | buena si autoriza conjuntos | recomendada junto al autorizador |
| Descarga autenticada mediada | elimina acceso directo y enumeración | requiere tratar históricos | media | una consulta por descarga | recomendada por defecto |
| Enlace temporal firmado | permite compartir sin sesión | nuevo contrato y operación de claves | media-alta | buena | sólo si existe caso institucional aprobado |
| Sesión con concesión temporal | sin cambio de esquema inicial | se pierde al expirar/cambiar nodo | baja | buena | sólo transición, no registro durable |

**Recomendación:** autorizador PHP + procedures actor/objetivo + descarga autenticada. Incorporar identidad
de archivo explícita antes de migrar consolidados. No implementar enlaces firmados por anticipación.

## 8. Archivos que requeriría una implementación posterior

### Valk

| Archivo | Cambio conceptual |
|---|---|
| `src/valk/gatekeeper.php` | sólo si se desea pasar contexto estructurado o motivos; el boolean actual ya sirve |
| `src/valk/alphonse.php` | reemplazar entrega directa `/o` por mediador autorizado |
| `src/valk/authorized-download.php` (nuevo) | servicio genérico, sin reglas de Alto Tabancura |
| `src/valk/download-registry.php` (nuevo) | contrato gate→resolver de archivo |

### Alto Tabancura

| Archivo | Cambio conceptual |
|---|---|
| `src/gate/actions.php` | asociar authorizers a consulta/generación/tabla |
| `src/gate/class/cCertificateAuthorization.php` (nuevo) | política y llamadas SQL de alcance |
| `src/gate/downloads.php` (nuevo) | registrar resolver de descarga del gate |
| `src/gate/class/cUsuario.php` | métodos autorizados actor+objetivo/conjunto |
| `src/gate/omega/xUsuario.php` | consumir consultas ya acotadas, sin confiar en filtros |
| `src/gate/omega/xCertificado.php` | generar sólo conjunto normalizado y coordinar emisión/archivo |
| `src/gate/js/jxCertificado.js` | conservar UX y manejar 403/404; no decidir permisos |
| `tests/…` | fixtures A/B, pruebas horizontales y ausencia de efectos parciales |

No se propone cambiar `cCertificado.php`: el contenido y formato PDF quedan fuera del alcance.

## 9. Compatibilidad y migración

- Conservar `POST /g`, `rawdata`, nombres de acciones y respuesta textual con URL.
- Puede conservarse temporalmente la forma `/o/<valor>`, pero `<valor>` debe ser identidad opaca y el
  router debe mediarla; el cliente no necesita conocer el cambio interno.
- Los archivos individuales históricos pueden asociarse por `Certificado.IdUsuario` y URL, con cuidado
  por la inconsistencia de extensiones.
- Consolidados pueden mapearse desde las filas que comparten URL; los 195 grupos multiusuario requieren
  validación y un índice/migración controlada.
- Los archivos tabla históricos no tienen asociación en `Certificado`: no deben abrirse globalmente por
  inferencia. Opciones: admin aprobado, cuarentena/no disponibilidad o migración desde otra evidencia.
- Bloquear anónimos puede romper enlaces guardados, pero no se halló un caso legítimo documentado. Debe
  medirse en logs antes de retirar cualquier compatibilidad temporal.

## 10. Decisiones funcionales requeridas

1. ¿Alumno puede consultar/generar/descargar únicamente lo propio?
2. ¿Docente abarca universidad completa o además se limita por sede/carrera?
3. ¿Administrador de clínica es global? Si no, ¿qué relación expresa su alcance?
4. ¿Existe compartición legítima sin sesión? ¿Quién la inicia y cuánto dura?
5. ¿Se exige conservar descargas históricas o sólo emitir nuevamente?
6. ¿Se registra al actor emisor y se auditan reintentos/fallos?
7. ¿Una lista mixta se rechaza completa? Se recomienda sí, sin filtrado silencioso.

Hasta resolver 1–4, no debe iniciarse la implementación de reglas por recurso.
