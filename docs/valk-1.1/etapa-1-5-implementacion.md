# Valk 1.1 · Etapa 1.5: implementación de autorización de certificados

**Estado:** implementada y validada en laboratorio local; no desplegada

**Rama:** `codex/valk-1.1-stage1-5-implementation`

**Fecha de evidencia:** 2026-11-05

## 1. Resultado

La implementación local cierra el acceso horizontal de generación y descarga para documentos nuevos:

- alumno: sólo recursos propios y sin generación múltiple;
- docente: alumnos de toda su universidad, derivada de la sesión;
- administrador: alcance global;
- anónimo: ninguna descarga PDF;
- conjuntos: validación completa antes de crear `Pending`;
- descarga: sesión, identificador opaco, estado `Ready` y autorización sobre todos los alumnos.

Se conservan `POST /g`, `rawdata`, nombres de acciones, navegación, generación individual/múltiple/tabla
y el contenido PDF. Los históricos no se eliminaron ni modificaron. Esta evidencia no demuestra todavía
el comportamiento de SmarterASP ni de la base productiva.

## 2. Matriz implementada

| Actor | Consulta/listado | Individual | Múltiple/tabla | Descarga nueva |
|---|---|---|---|---|
| Alumno | su ficha; el ID del navegador se ignora | sólo propio y con vacunas | denegada | sólo documentos que contienen exclusivamente al actor |
| Docente | sólo universidad de sesión, aunque manipule filtros | alumno de su universidad | todos los objetivos deben pertenecer a su universidad | todos los alumnos del documento deben pertenecer a su universidad |
| Administrador | global | global | global | global |
| Anónimo | acciones privadas denegadas | denegada | denegada | `401`, sin bytes PDF |

ID inexistente produce `404`; lista vacía, duplicada, no entera o alumno sin vacunas produce `400` sin
efectos. Un objetivo existente fuera de alcance produce `403` en generación. La descarga usa `404` para
no distinguir documento inexistente de documento ajeno.

## 3. Diseño implementado

```mermaid
sequenceDiagram
    actor C as Cliente autenticado
    participant G as Gatekeeper
    participant P as CertificateAuthorization
    participant DB as SQL Server local
    participant H as Generador PDF
    participant FS as Filesystem privado
    participant A as Alphonse

    C->>G: POST /g + objetivos + CSRF
    G->>P: authorizer(actor de sesión, objetivos)
    P->>DB: spValk11_AutorizarUsuarios
    DB-->>P: existencia, pertenencia, vacunas
    P-->>G: true o rechazo 400/403/404
    G->>DB: crear documento Pending + relaciones
    G->>H: generar contenido existente
    H->>FS: escribir temporal y rename atómico
    G->>DB: revalidar actor, registrar emisiones, Ready
    G-->>C: /o/id-opaco.pdf
    C->>A: GET con cookie de sesión
    A->>DB: resolver Ready y autorizar todos los alumnos
    DB-->>A: nombre físico interno
    A->>FS: servir PDF
```

No existe una transacción distribuida SQL/filesystem. La consistencia se obtiene con estado y
compensación: el archivo se genera como temporal, se mueve atómicamente, SQL revalida e inserta todas
las emisiones dentro de una transacción y recién entonces marca `Ready`. Ante una excepción, se borran
temporal/final y el documento queda `Failed`. Un `Pending` nunca es descargable.

## 4. Cambios PHP

| Archivo | Responsabilidad |
|---|---|
| `src/gate/class/cCertificateAuthorization.php` | normaliza IDs, deniega por defecto, consulta pertenencia y resuelve descarga |
| `src/gate/actions.php` | registra los authorizers de individual/múltiple/tabla |
| `src/gate/class/cUsuario.php` | contratos SQL nuevos y universidad docente derivada de sesión |
| `src/gate/omega/xCertificado.php` | generación temporal, identidad opaca, estados y compensación |
| `src/gate/js/jxCertificado.js` y bundle | una selección de varios alumnos usa una única operación atómica |
| `src/valk/gatekeeper.php` | interpreta de forma genérica rechazos controlados del authorizer |
| `src/valk/alphonse.php` | exige sesión y media PDFs por ID opaco; no acepta nombres históricos |
| `src/gate/construct.php` | carga la política de la aplicación |

La regla de alumnos/universidades no fue incorporada al núcleo Valk.

## 5. SQL versionado

La migración `database/migrations/001_valk11_certificate_authorization.sql` agrega:

- `ValkCertificateDocument`: ID público, nombre físico, tipo, actor, estado y tiempos;
- `ValkCertificateDocumentUser`: relación N:M exacta entre documento y alumnos;
- `spValk11_AutorizarUsuarios`: autorización set-based;
- `spValk11_CertificadoIniciar`: revalidación y creación `Pending`;
- `spValk11_CertificadoCompletar`: revalidación, emisiones heredadas y transición atómica a `Ready`;
- `spValk11_CertificadoFallar`: compensación a `Failed`;
- `spValk11_CertificadoDescargar`: resolución sólo para actor autorizado y documento `Ready`.

Sólo se crearon PK y restricciones únicas necesarias para identidad/búsqueda. No se agregaron índices
especulativos a tablas heredadas.

## 6. Históricos

Hechos verificados:

- los archivos y filas históricas permanecen intactos;
- una URL antigua no demuestra propietario y puede representar muchos alumnos;
- `/o/<nombre-predecible>.pdf` devuelve `401` sin sesión y `404` con sesión;
- ningún histórico se enlazó por inferencia de nombre.

Pendiente institucional: recuperación administrativa autenticada y auditable de históricos no
migrables. No se implementó porque exige decidir conservación, reemisión, consumidores externos y
evidencia suficiente de participantes. Hasta entonces, la alternativa segura es reemitir un documento
nuevo desde alumnos autorizados.

## 7. Evidencia de pruebas

| Suite | Resultado | Alcance |
|---|---:|---|
| `tests/run.sh` | 89/89 | login, perfiles, CRUD, PDF 1/2/3 dosis, múltiple y tabla |
| `tests/security-contracts.sh` | 39/39 | sesión, CSRF, dispatcher, rutas y perfiles |
| `tests/certificate-authorization.sh` | 23/23 | AC-01–AC-23, efectos y continuidad de sesión |
| `tests/certificate-concurrency.sh` | aprobada | 4 generaciones simultáneas del mismo alumno |

Concurrencia local: cuatro solicitudes produjeron cuatro IDs distintos, cuatro documentos `Ready`,
cuatro emisiones y cuatro PDFs válidos en **147 ms** para el tramo concurrente medido. Es una medición
orientativa de laboratorio, no un p95 productivo ni una prueba de carga.

## 8. Compatibilidad y diferencias deliberadas

Se mantiene el contrato AJAX de generación y la respuesta sigue siendo una URL. Cambia el significado
del segmento: ya no es el nombre físico, sino un ID opaco. Descargar esa URL requiere la misma sesión.
Los consumidores que copiaban enlaces a terceros dejan de funcionar por decisión D-08.

`Certificado.URL` conserva una referencia física interna para compatibilidad de auditoría; el navegador
no la recibe. No se encontró un lector PHP de esa columna, pero consumidores SQL externos no están
inventariados y deben verificarse antes del despliegue.

## 9. Commits por bloque

| Commit | Bloque |
|---|---|
| `1359fa1` | A · fixtures y 23 pruebas |
| `618b5ea` | B · autorización central |
| `1379dad` | C · contratos SQL |
| `b2683cf` | D · generación consistente |
| `12fc1e9` | E · descarga mediada |
| `62b2a0f` | validación de concurrencia |
| `17c8f9c` | atomicidad del flujo múltiple en frontend |

No hubo push, merge, despliegue ni cambios en producción.
