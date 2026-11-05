# Registro de decisiones

| ID | Decisión | Fecha | Estado |
|---|---|---|---|
| D-01 | Adoptar PHP 8.5 como runtime soportado | 2026-10-29 | vigente |
| D-02 | Evolucionar Valk incrementalmente y gobernar el trabajo por etapas | 2026-11-02 | vigente |
| D-03 | Registrar explícitamente las acciones despachables | 2026-11-02 | vigente |
| D-04 | Usar errores HTTP controlados con compatibilidad AJAX central | 2026-11-02 | vigente |
| D-05 | Investigar la autorización de certificados antes de modificarla | 2026-11-02 | vigente |
| D-06 | Proteger con CSRF las acciones que corresponda | 2026-11-02 | vigente |
| D-07 | Mantener la Etapa 1.5 como investigación sin implementar reglas funcionales | 2026-11-02 | reemplazada por D-08 |
| D-08 | Aplicar autorización horizontal a certificados | 2026-11-05 | vigente |
| D-09 | Trabajar Valk 1.1 en un único checkout y ramas sucesivas | 2026-11-05 | vigente |

## D-01: Adoptar PHP 8.5 como runtime soportado

**Fecha:** 2026-10-29 | **Decidió:** Álvaro Vargas | **Estado:** vigente

**Contexto:** El hosting SmarterASP ejecuta PHP 8.5.12 y la aplicación heredada contenía sintaxis y funciones incompatibles o deprecadas. Ocultar los avisos no resolvía el riesgo de fallos en login, codificación, exportación y generación de certificados.

**Alternativas descartadas:**

- Mantener PHP 8.2 — no coincide con el runtime disponible en producción y se acerca al fin de soporte de seguridad.
- Suprimir avisos de PHP — oculta síntomas sin corregir las incompatibilidades.
- Reescribir la aplicación completa — excede el objetivo urgente de recuperar y estabilizar el servicio.

**Decisión:** PHP 8.5 es el runtime soportado; el laboratorio usa PHP 8.5.12 y Microsoft Drivers for PHP for SQL Server 5.13.3, preservando los contratos heredados mientras se reemplazan APIs incompatibles.

**Consecuencias asumidas:** Se mantiene temporalmente el framework Valk y parte de sus dependencias heredadas. Todo cambio debe pasar lint en PHP 8.5 y las pruebas de login, codificación, PDF, XLSX y certificados.

**Condiciones de revisión:** Revisar al acercarse el fin de soporte de PHP 8.5, si SmarterASP cambia el runtime disponible o si una dependencia esencial exige otra versión.

## D-02: Evolucionar Valk incrementalmente y gobernar el trabajo por etapas

**Fecha:** 2026-11-02 | **Decidió:** Álvaro Vargas | **Estado:** vigente

**Contexto:** Valk debe convertirse en una base más segura, robusta, eficiente y mantenible para Alto
Tabancura sin perder sus convenciones, su renderizado HTML parcial ni los contratos utilizados por la
aplicación. El riesgo principal es corregir el núcleo sin una línea base que permita distinguir una
mejora de seguridad de una regresión funcional.

**Alternativas descartadas:**

- Reescribir Valk desde cero — aumenta el riesgo de perder contratos implícitos y excede el propósito inmediato.
- Implementar todas las etapas en una sola entrega — impide aislar regresiones y decisiones de seguridad.
- Introducir SPA, ORM o infraestructura adicional — no resuelve los defectos prioritarios y cambia la identidad del framework.

**Decisión:** Valk 1.1 evolucionará incrementalmente, con compatibilidad hacia Alto Tabancura, una
etapa autorizada a la vez, cambios pequeños, pruebas y commits separados; la Etapa 1 no comienza sin
aprobación posterior a la caracterización de Etapa 0.

**Consecuencias asumidas:** Durante la transición convivirán mecanismos heredados y adaptadores de
compatibilidad. Parte de la deuda interna permanecerá hasta que la seguridad y la línea base estén
resueltas. Los cambios que requieran reglas funcionales de Alto Tabancura se detendrán para validación.

**Condiciones de revisión:** Reabrir si aparecen otras aplicaciones activas con contratos incompatibles,
si la caracterización demuestra que un adaptador incremental no es viable o si un incidente obliga a
una contención inmediata fuera del orden previsto.

## D-03: Registrar explícitamente las acciones despachables

**Fecha:** 2026-11-02 | **Decidió:** Álvaro Vargas | **Estado:** vigente

**Contexto:** Gatekeeper carga funciones globales y ejecuta el nombre recibido en `rawdata`. La
caracterización encontró 84 funciones cargadas, incluidas acciones, helpers y herramientas internas,
sin una política central que distinga acceso público, autenticado o administrativo.

**Alternativas descartadas:**

- Registrar automáticamente todas las funciones — conservaría la exposición que se busca corregir.
- Inferir permisos por carpeta o prefijo — `omega` mezcla acciones de distintos niveles.
- Reescribir handlers como controladores — rompe compatibilidad y excede Valk 1.1.

**Decisión:** `src/gate/actions.php` declarará explícitamente nombre, callable, nivel, método,
parámetros, CSRF y autorizador opcional. El núcleo aplicará denegación por defecto sin cambiar los
nombres públicos, `/g`, `rawdata` ni las respuestas exitosas.

**Consecuencias asumidas:** Toda acción legítima debe inventariarse. Una omisión se manifestará como
`404` y debe corregirse en el registro, no reabriendo el despacho global.

**Condiciones de revisión:** Revisar si otra aplicación Valk no puede expresar su política con este
registro sencillo o si aparecen acciones que requieran una composición de políticas no representable.

## D-04: Usar errores HTTP controlados con compatibilidad AJAX central

**Fecha:** 2026-11-02 | **Decidió:** Álvaro Vargas | **Estado:** vigente

**Contexto:** Las acciones inexistentes producen `500` y el frontend no tiene un tratamiento uniforme
de errores de autenticación o autorización.

**Alternativas descartadas:**

- Mantener `200` con scripts de error — oculta el resultado real a clientes, logs y pruebas.
- Modificar individualmente cada consumidor — multiplica cambios y riesgo de regresión.

**Decisión:** Valk devolverá `400`, `401`, `403` o `404` según corresponda, sin trazas ni detalles
internos, y `valk.core.js` los tratará centralmente. Las respuestas exitosas conservarán su formato.

**Consecuencias asumidas:** El cliente base debe convertir `401` en retorno al acceso y entregar un
mensaje genérico para otros rechazos. Las pruebas deben validar tanto denegación como acceso legítimo.

**Condiciones de revisión:** Revisar si un consumidor no-jQuery depende documentadamente de respuestas
`200` para errores o si el hosting reemplaza los cuerpos de errores de forma incompatible.

## D-05: Investigar la autorización de certificados antes de modificarla

**Fecha:** 2026-11-02 | **Decidió:** Álvaro Vargas | **Estado:** vigente

**Contexto:** La hipótesis alumno-propio, docente-universidad y administrador-alcance es razonable,
pero el repositorio no contiene procedures ni evidencia suficiente sobre relaciones y excepciones.

**Alternativas descartadas:**

- Confiar en el identificador enviado por el navegador — no demuestra autorización.
- Implementar inmediatamente la hipótesis — podría alterar reglas legítimas no documentadas.
- Mantener descarga pública como solución — conserva el riesgo de acceso horizontal.

**Decisión:** la Etapa 1 sólo investigará consultas, generación, registro y descarga; preparará matriz
y pruebas propuestas. No modificará `xCertificado.php`, SQL ni reglas de descarga sin nueva aprobación.

**Consecuencias asumidas:** El riesgo horizontal permanecerá parcialmente abierto después de asegurar
el dispatcher. Debe quedar visible como riesgo pendiente y no declararse resuelto.

**Evidencia de Etapa 1:** `spSel_Usuario_Certificado`, `spSel_Usuario_Vacunas`,
`spSel_Usuario_CertificadoTabla` y `spIns_Certificado` reciben el objetivo, pero no el actor. El listado
paginado recibe al actor sólo para determinar estados visibles, y `/o/<archivo>` no exige sesión. La
matriz y pruebas propuestas quedaron en `docs/valk-1.1/autorizacion-certificados.md`.

**Condiciones de revisión:** Reabrir cuando exista evidencia SQL, relaciones por perfil y validación
funcional suficiente para aprobar una matriz de autorización por recurso.

## D-06: Proteger con CSRF las acciones que corresponda

**Fecha:** 2026-11-02 | **Decidió:** Álvaro Vargas | **Estado:** vigente

**Contexto:** Todas las operaciones utilizan cookies de sesión y `/g` no valida que una solicitud haya
sido originada por la aplicación.

**Alternativas descartadas:**

- Confiar sólo en `SameSite` — es defensa adicional, no reemplaza el token en operaciones sensibles.
- Cambiar la firma de `$.RawData()` — afectaría todos los consumidores.
- Incluir tokens en URLs — aumenta exposición en historial y logs.

**Decisión:** Valk generará tokens impredecibles vinculados a sesión, los enviará fuera de URLs, los
adjuntará centralmente a AJAX y rechazará tokens ausentes o inválidos según la política de la acción.

**Consecuencias asumidas:** Login, logout, recuperación y rotación de sesión deben mantener sincronizado
el token del navegador. Las pruebas existentes necesitarán obtener y conservar el token como el cliente.

**Condiciones de revisión:** Revisar si se incorporan clientes sin navegador, autenticación sin cookies
o una política de origen que permita retirar CSRF con garantías equivalentes.

## D-07: Mantener la Etapa 1.5 como investigación sin implementar reglas funcionales

**Fecha:** 2026-11-02 | **Decidió:** Álvaro Vargas | **Estado:** reemplazada por D-08

**Contexto:** La Etapa 1 cerró autorización por perfil, pero confirmó que generación y descarga no
validan propiedad. Alumno-propio, docente-universidad y administrador-global son hipótesis razonables,
pero pueden cambiar acceso legítimo y requieren validación institucional.

**Alternativas descartadas:**

- Implementar inmediatamente las hipótesis — convertiría inferencias en reglas de negocio sin aprobación.
- Mantener el acceso actual sin diseñar solución — prolongaría una exposición crítica sin preparar su cierre.

**Decisión:** La Etapa 1.5 sólo investigará, diseñará matriz, arquitectura, pruebas, riesgos y plan; no
modificará PHP funcional, SQL, PDFs, runtime, producción ni despliegues.

**Consecuencias asumidas:** La brecha horizontal permanece abierta en el estado actual. La salida de
esta etapa es una decisión informada, no una remediación ni evidencia de seguridad en producción.

**Condiciones de revisión:** Cerrar esta restricción únicamente cuando Álvaro Vargas apruebe por escrito
el alcance de alumno, docente, administrador y descarga anónima, habilitando una etapa de implementación.

## D-08: Aplicar autorización horizontal a certificados

**Fecha:** 2026-11-05 | **Decidió:** Álvaro Vargas | **Estado:** vigente

**Contexto:** La investigación de Etapa 1.5 confirmó que el control por perfil no relaciona al actor
autenticado con el alumno o documento solicitado. Álvaro Vargas aprobó expresamente las reglas
funcionales que permiten cerrar esta exposición sin cambiar los casos de uso legítimos.

**Alternativas descartadas:**

- Mantener la Etapa 1.5 sólo como investigación — deja vigente la autorización horizontal insuficiente confirmada en D-07.
- Confiar en filtros, identificadores o nombres enviados por el navegador — el cliente no constituye una frontera de autorización.
- Autorizar únicamente en PHP o únicamente en SQL — una sola barrera no cubre simultáneamente despacho, cambio de alcance y registro de emisión.
- Conservar enlaces anónimos por compatibilidad — conocer una URL no demuestra autorización y no existe un caso institucional aprobado que lo exija.

**Decisión:** El alumno sólo puede consultar, generar y descargar recursos propios; el docente puede
operar sobre alumnos de toda su universidad, derivada de la sesión; el administrador tiene alcance
global; y toda descarga exige autenticación. La aplicación usará `authorizer` por recurso, contratos SQL
con actor y objetivo, generación masiva validada completamente antes de producir resultados y descargas
mediadas mediante identificadores opacos. D-08 reemplaza la restricción de implementación de D-07.

**Consecuencias asumidas:** Se conservan `POST /g`, `rawdata`, nombres de acciones, navegación y formato
PDF, pero las URLs históricas dejan de conceder acceso por sí solas. Los documentos históricos cuya
pertenencia no pueda demostrarse se reservan para recuperación administrativa explícita y auditable.
La política de retención, limpieza o regeneración histórica permanece fuera de esta decisión.

**Condiciones de revisión:** Reabrir si la institución acredita consumidores externos legítimos de
enlaces anónimos, limita el alcance docente por sede o carrera, modifica el alcance global del
administrador o establece una política formal de conservación documental incompatible.

## D-09: Trabajar Valk 1.1 en un único checkout y ramas sucesivas

**Fecha:** 2026-11-05 | **Decidió:** Álvaro Vargas | **Estado:** vigente

**Contexto:** El aislamiento mediante un segundo worktree hizo menos visible la documentación y creó
dos carpetas del mismo proyecto. El trabajo seguirá aislado por ramas, pero debe ser accesible desde el
directorio habitual de Alto Tabancura.

**Alternativas descartadas:**

- Mantener un worktree adicional permanente — duplica carpetas y dificulta encontrar los entregables.
- Implementar directamente sobre `main` o `qa` — elimina el aislamiento necesario para revisión y merge posterior.

**Decisión:** Valk 1.1 se desarrollará en un único checkout del repositorio, cambiando a ramas derivadas
de `main` y conservando cada etapa como ancestro; la integración a `main` se realizará posteriormente
mediante un merge explícito.

**Consecuencias asumidas:** Antes de cambiar de rama deben preservarse los cambios locales no
relacionados. No se trabajará simultáneamente en dos ramas del repositorio desde carpetas diferentes.

**Condiciones de revisión:** Revisar únicamente si se necesita trabajo concurrente real sobre ramas
incompatibles y Álvaro Vargas autoriza expresamente recuperar el uso de worktrees.
