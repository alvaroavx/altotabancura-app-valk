# Investigación de autorización de certificados

**Estado:** evidencia para decisión; sin implementación de reglas nuevas  
**Decisión aplicable:** D-05

## Conclusión

La aplicación autentica el acceso a las acciones de generación, pero no demuestra autorización sobre
el alumno solicitado. Los procedures de certificado reciben el identificador objetivo y no el actor.
La descarga de un archivo generado es una ruta pública por nombre. Por ello, la política preliminar
alumno-propio, docente-universidad y administrador-alcance todavía no está implementada de extremo a
extremo.

## Hechos verificados

### Flujo real

| Etapa | Código/procedure | Datos de autoridad disponibles | Control observado |
|---|---|---|---|
| Consultar alumnos | `Usuario::GetPaginado` → `spSel_Usuario_Paginado` | sesión y `IdUsuario` actor | el actor sólo determina estados visibles; universidad sigue siendo filtro solicitado |
| Generar individual/múltiple | `GenerarCertificado` → `CrearCertificado` | `idusuario` o `usuarios` del navegador | registro exige sesión/perfil, sin autorizador de recurso |
| Obtener identidad | `spSel_Usuario_Certificado` | sólo `@IdUsuario` objetivo | no recibe actor ni valida universidad |
| Obtener vacunas | `spSel_Usuario_Vacunas` | sólo `@IdUsuario` objetivo | no recibe actor ni valida universidad |
| Registrar emisión | `spIns_Certificado` | objetivo, hash y URL | inserta sin actor emisor ni comprobación de alcance |
| Generar tabla | `spSel_Usuario_CertificadoTabla` | sólo `@IdUsuario` objetivo | no recibe actor ni valida universidad |
| Descargar | `GET /o/<archivo>.pdf` | nombre de archivo | no exige sesión, propietario ni perfil |

`spRec_Usuario_Autentificar` sí obtiene `IdUniversidad` desde la sede y la sesión conserva ese valor.
Sin embargo, `spSel_Usuario_Paginado` no compara la universidad del actor: acepta
`@IdUniversidad = 0` o cualquier universidad pedida. La preselección de la UI no es una barrera de
seguridad.

`xCertificado.php` construye certificados individuales, múltiples y tabla directamente desde los
identificadores recibidos. No se encontró un callback de autorización ni una comparación con
`Sesion('idusuario')` o `Sesion('universidad')`.

### Separación framework/aplicación

- **Valk:** debe proporcionar el punto de extensión `authorizer`, rechazo uniforme y ruta de descarga
  protegible. Esos mecanismos ya existen parcialmente en el registro, pero `/o` aún no tiene política.
- **Alto Tabancura:** debe definir quién puede consultar, emitir, registrar y descargar cada recurso.
  Esa regla pertenece al negocio y no puede inferirse únicamente desde Valk.
- **SQL:** los procedures actuales no sirven como frontera de autorización porque no reciben el actor.

## Inferencias que requieren validación del arquitecto

- “Universidad del docente” parece ser el alcance natural porque se deriva durante login y se usa para
  inicializar filtros.
- No existe evidencia suficiente para saber si un administrador es global o está limitado por
  universidad.
- No está definido si un certificado ya emitido debe ser público mediante URL, temporal, revocable o
  accesible sólo para el propietario y personal autorizado.
- Tampoco está definido si docente puede emitir múltiples certificados de toda su universidad o sólo
  de resultados visibles bajo filtros adicionales.

## Matriz propuesta para decisión

| Operación | Alumno | Docente | Administrador | Estado actual |
|---|---|---|---|---|
| Consultar ficha/vacunas | sólo propio | alumno de universidad autorizada | según alcance por confirmar | no se valida por recurso en generación |
| Generar individual | sólo propio | alumno autorizado | según alcance | cualquier objetivo autenticado compatible con la acción |
| Generar múltiple | no recomendado | sólo conjunto completamente autorizado | según alcance | `GenerarCertificado` acepta lista del navegador, incluso para alumno |
| Generar tabla | no | sólo conjunto completamente autorizado | según alcance | perfil docente/admin, sin validar cada elemento |
| Registrar emisión | registrar actor y objetivo autorizados | igual | igual | sólo se guarda objetivo/hash/URL |
| Descargar | propio o vínculo seguro según decisión | recurso autorizado | según alcance | pública por nombre de archivo |

Esta tabla es una **recomendación**, no una descripción de reglas ya aprobadas.

## Pruebas de autorización horizontal propuestas

Preparar fixtures sintéticos de dos universidades A/B y ejecutar, para cada acción, un caso permitido y
uno denegado:

1. Alumno A genera su certificado; alumno A intenta generar el de alumno B.
2. Alumno A intenta usar `multiple=1` y una lista ajena.
3. Docente A consulta alumno A y no puede ampliar el filtro a universidad B.
4. Docente A genera individual/múltiple/tabla con alumnos A; una lista mixta A+B se rechaza completa.
5. Administrador global o acotado ejecuta los casos que se decidan explícitamente.
6. Usuario anónimo, alumno ajeno y docente ajeno intentan descargar un PDF existente.
7. Un identificador inexistente, removido o sin vacunas produce respuesta controlada sin archivo parcial.
8. Cada rechazo deja sin cambios `Certificado` y no crea archivos.

Las pruebas deben consultar relaciones desde el servidor y nunca aceptar la universidad enviada por el
navegador como prueba. Los casos negativos deben esperar `403` o `404` según la política acordada.

## Alternativas para la siguiente decisión

### A. Autorizador PHP antes de los handlers — recomendada como primer paso

Resolver el objetivo desde SQL con el actor de sesión, validar todos los elementos de listas y ejecutar
el handler sólo si el conjunto completo está permitido. Aprovecha el campo `authorizer` del registro y
minimiza cambios al contrato público.

### B. Procedures nuevos que reciban actor y objetivo

Entrega una frontera más fuerte y transaccional, pero requiere cambios SQL coordinados y pruebas de
contrato. Puede ser la evolución posterior del paso A.

### C. URL firmada/temporal para descarga

Sirve cuando se requiere compartir sin sesión, pero necesita reglas de caducidad, revocación y secreto.
No resuelve por sí sola la autorización de generación.

## Decisiones pendientes

1. ¿Administrador es global o pertenece a una universidad?
2. ¿Un docente puede ver y emitir para toda su universidad o sólo para sedes/carreras asignadas?
3. ¿Se permite generación múltiple a alumnos? La UI no la ofrece, pero la acción hoy lo acepta.
4. ¿Quién puede volver a descargar y durante cuánto tiempo?
5. ¿Debe registrarse el actor emisor además del alumno objetivo?
6. ¿Una lista mixta debe rechazarse completa o filtrar silenciosamente elementos? Se recomienda rechazo
   atómico para evitar resultados ambiguos.
