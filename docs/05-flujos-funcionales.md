# 05 · Flujos funcionales

## Ingreso

1. `$.LoadCore()` pide `LoadMidBlock`. Sin sesión muestra el formulario; con sesión, la vista del perfil.
2. `Autentificar` llama `spRec_Usuario_Autentificar`, que devuelve al usuario solo si está publicado y la contraseña coincide.
3. `IniciarSesion` renueva la sesión y guarda usuario, perfil y universidad.

La sesión vence a los 30 minutos sin actividad: la siguiente acción responde 401 y el portal vuelve al ingreso. No hay registro ni recuperación de contraseña. La de un docente la cambia un administrador en su ficha.

## Certificado

```mermaid
sequenceDiagram
    actor U as Usuario
    participant G as gatekeeper
    participant C as xCertificado
    participant S as SQL Server
    U->>G: GenerarCertificado
    G->>S: AutorizarUsuarios (perfil, alumno, vacunas)
    G->>C: alumnos autorizados
    C->>S: CertificadoIniciar → Pending
    C->>C: arma el PDF en memoria para comprobarlo
    C->>S: CertificadoCompletar → Ready y Certificado
    C-->>U: dirección /o/id.pdf
    U->>G: GET /o/id.pdf
    G->>S: CertificadoDescargar (vuelve a autorizar)
    G-->>U: PDF armado con los datos vigentes
```

- Si algo falla, el documento queda `Failed` y no se entrega dirección.
- La sesión recuerda los últimos 20 documentos. Desde otra sesión, o pasados esos 20, el enlace responde 404 y se emite uno nuevo.

| Tipo | Contenido | Nombre |
|---|---|---|
| Individual | Un alumno | `CertificadoVacunas_<RUT>.pdf` |
| Conjunto | Una página por alumno, en un solo PDF | `consolidado.pdf` |
| Tabla | Una fila por alumno, hasta cinco dosis | `ConsolidadoCertificadosVacunas.pdf` |

El certificado lleva logo, nombre, RUT, tabla de vacunas con lote, dosis y fecha, firma digitalizada, código de validación y fecha de emisión. La posición de la firma depende de la cantidad de dosis (`Certificado::Signature`).

## Alumno

`VistaAlumno` muestra sus datos, sus dosis y el botón para descargar el certificado.

## Docente

1. La vista parte con el buscador y, plegados, los filtros de sede, carrera y fecha de vacunación. La universidad es fija.
2. Los filtros se aplican al pulsar **Buscar** o Enter. Cambiar de página conserva la búsqueda aplicada y reinicia la selección.
3. Al marcar alumnos se habilita la descarga; desde seis, también el formato tabla.
4. La guía propone una búsqueda de ejemplo con `SedeGuiaDocente`.

## Administrador

El menú tiene seis secciones: Alumnos, Docentes, Universidades, Sedes, Carreras y Vacunas. Cada una muestra solo su panel.

### Buscar alumnos

- Buscador por nombre, apellido o RUT, y un filtro de cada tipo a la vez: universidad, sede, carrera y fecha de vacunación.
- La tabla se ordena por columna y muestra 10, 20, 50, 100, 200 o 500 filas. El paginador permite ir a una página.

### Ficha del alumno

Se abre en un modal con dos pestañas, **Datos** y **Vacunas**. **Guardar** envía ambas.

- **Agregar una dosis** la crea en ese momento, como «SIN INFORMACIÓN» y con la fecha de hoy. Se completa y se guarda después.
- **Quitar una dosis** la borra en ese momento, tras confirmar.
- Las dosis y los datos se guardan en peticiones separadas, sin una transacción común.
- La fecha de nacimiento es opcional.

### Docentes y catálogos

- Crear y editar abren un modal. Los campos obligatorios vacíos se marcan y, si el guardado falla, no se pierde lo escrito.
- La contraseña del docente aparece como `******`; si no se cambia, se conserva la actual.
- Al guardar se mantienen el filtro, el orden, la cantidad de filas y la página.
- Toda eliminación pide confirmación. Si el registro está en uso, el botón aparece inactivo y explica el motivo.
- Cerrar un modal con cambios sin guardar pide confirmación.

### Recorrido guiado

**Ayuda → Cómo usar el portal** explica cada sección sobre las pantallas reales. Solo existe para el administrador en escritorio, desde 57 rem. Cambia de sección, carga la lista y abre formularios, pero nunca guarda. Al salir repone la sección, el menú y la lista.

Los pasos están en el arreglo `steps` de `gate/js/alto-tabancura-admin-tour.js`. **Si cambia una pantalla, hay que revisar ahí su texto y su selector.**
