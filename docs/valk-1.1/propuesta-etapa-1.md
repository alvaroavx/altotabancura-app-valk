# Valk 1.1 · Propuesta técnica para Etapa 1

**Estado:** propuesta; no implementada  
**Objetivo:** introducir seguridad en el núcleo sin cambiar casos de uso legítimos ni contratos
públicos de Alto Tabancura.

## 1. Solución mínima recomendada

No crear un router paralelo ni introducir dependencias externas. Agregar un registro declarativo de
acciones y un pequeño adaptador delante de los handlers existentes.

Cada entrada declararía:

- nombre público actual (`GenerarCertificado`, `LoadAdmin`, etc.);
- callable legado;
- nivel `public`, `authenticated` o `admin`;
- método HTTP permitido;
- parámetros obligatorios;
- si exige CSRF;
- callback opcional de autorización de recurso.

Gatekeeper seguiría decodificando `rawdata` y entregando el mismo arreglo a los handlers. La
diferencia es que una acción desconocida o no autorizada se rechazaría antes de llamar PHP.

### Alternativas descartadas

- **Atributos PHP en handlers:** obligan a editar decenas de funciones de aplicación.
- **Permisos inferidos por prefijo/carpeta:** `omega` mezcla acciones públicas, autenticadas y admin.
- **Lista simple de nombres sin política:** limita ejecución arbitraria, pero no resuelve autorización.
- **Reescribir handlers como controladores:** excede Valk 1.1 y rompe compatibilidad.

## 2. Archivos candidatos

### Núcleo

| Archivo | Cambio propuesto |
|---|---|
| `src/valk/gatekeeper.php` | validar petición, resolver acción registrada, comprobar política y normalizar rechazo |
| `src/valk/action-registry.php` (nuevo) | registro pequeño y sin dependencias de acciones/callables/políticas |
| `src/valk/tools/tSesion.php` | predicados de autenticación/autorización y cierre completo de sesión |
| `src/valk/loader.php` | aplicar política de sesión antes de `session_start()` |
| `src/valk/ro/rLogin.php` | regenerar ID al autenticar y limpiar cookie al cerrar |
| `src/valk/js/v1.0/valk.core.js` | adjuntar CSRF y tratar 400/401/403 sin cambiar llamadas `$.RawData()` |
| `src/valk/alphonse.php` | normalizar rutas, restringir raíces y eliminar inclusiones no previstas |
| `src/valk/ro/rDebug.php` | impedir exposición de depuración fuera de desarrollo autorizado |

### Aplicación y pruebas

| Archivo | Cambio propuesto | ¿Requiere autorización adicional? |
|---|---|---|
| `src/gate/actions.php` (nuevo) | declarar acciones de Alto Tabancura y su nivel | no, si sólo expresa intención confirmada |
| `src/gate/omega/xCertificado.php` | callback de propiedad/alcance para emisión | sí: regla funcional de alumno/docente/admin |
| servicio de descarga por `/o` | comprobar propietario/rol antes de entregar | sí: retención y reglas de descarga |
| `tests/run.sh` | conservar los 76 casos legítimos | no |
| `tests/security-contracts.sh` (nuevo) | acciones desconocidas, sesión, CSRF, roles, IDOR y rutas | no para tests; las reglas esperadas sí requieren validación |
| `docs/valk-1.1/` | registrar evidencia, decisiones y compatibilidad | no |

Si la seguridad de certificados exige adaptar `xCertificado.php`, la intervención se detendrá antes
de ese cambio, tal como exige el encargo.

## 3. Orden recomendado

# Plan: Valk 1.1 · Etapa 1
**Fecha del plan:** 2026-11-02 | **Versión:** 0.1 | **Estado:** borrador

## Resumen ejecutivo

Se propone asegurar primero el dispatcher y la sesión, manteniendo `/g`, `rawdata`, nombres de
acción y respuestas HTML. El principal riesgo es clasificar mal una acción o imponer autorización de
recursos sin una regla funcional confirmada. No hay calendario: la capacidad del equipo no fue informada.

## Supuestos

1. Una jornada-persona representa esfuerzo de ingeniería, no una fecha ni dedicación disponible.
2. Las 76 verificaciones continúan disponibles; si dejan de ser reproducibles, se detiene la etapa.
3. Los procedures no cambian durante esta etapa; si cambian, se necesitan pruebas de contrato.
4. La aplicación continúa bajo PHP 8.5 y el protocolo AJAX actual.

## Fases y tareas

| # | Tarea | Entregable verificable | Depende de | Estimación (opt/prob/pes) | Ruta crítica |
|---|---|---|---|---|---|
| 1 | Acordar matriz de acciones | cada acción con nivel y dueño | Etapa 0 | 0.5 / 1 / 2 jornadas-persona | sí |
| 2 | Escribir pruebas negativas | suite falla frente al runtime actual por motivos esperados | 1 | 1 / 2 / 4 | sí |
| 3 | Implementar registro/adaptador | desconocidas rechazadas y 76 casos verdes | 2 | 1 / 2 / 4 | sí |
| 4 | Endurecer sesión | regeneración, cookie, logout y expiración probados | 3 | 1 / 2 / 4 | sí |
| 5 | Incorporar CSRF compatible | llamadas actuales funcionan y peticiones sin token fallan | 4 | 1 / 3 / 5 | sí |
| 6 | Normalizar Alphonse | rutas válidas verdes; traversal/inclusión rechazados | 3 | 1 / 3 / 6 | no |
| 7 | Proteger debug y errores | ninguna respuesta/log expone secretos | 3 | 0.5 / 1 / 3 | no |
| 8 | Diseñar autorización de archivos | regla aprobada y tests de IDOR preparados | 1 | 1 / 2 / 4 | sí |
| 9 | Validar compatibilidad completa | matriz por rol y diferencias documentadas | 4–8 | 1 / 2 / 5 | sí |

## Dependencias externas

| Dependencia | Responsable externo | Fecha límite | Plan B |
|---|---|---|---|
| Regla de acceso a certificados | Álvaro Vargas + responsable funcional clínica | antes de tarea 8 | no modificar emisión/descarga; contener sólo dispatcher |
| Contratos de procedures | responsable de SQL Server | antes de cambiar parámetros | tratarlos como caja negra y no modificar acceso a datos |
| Capacidad del equipo | Álvaro Vargas | antes de calendarizar | mantener estimaciones sólo como esfuerzo |

## Hitos

| Hito | Criterio de cumplimiento | Fecha probable |
|---|---|---|
| Política aprobada | matriz pública/autenticada/admin revisada | pendiente de capacidad y aprobación |
| Dispatcher contenido | desconocidas y roles rechazados; 76 casos verdes | pendiente |
| Sesión/CSRF contenidos | pruebas negativas verdes, flujos legítimos verdes | pendiente |
| Etapa 1 validada | sin regresiones críticas y matriz firmada | pendiente |

## Decisiones que requiere el jefe de proyecto

1. **Fuente de política:** registro explícito en `gate/actions.php` frente a inferencia por nombres.
   Recomendación: registro explícito.
2. **Respuestas de seguridad:** HTTP 400/401/403 más manejador AJAX global frente a respuestas 200
   con scripts. Recomendación: estados HTTP reales con adaptador de frontend.
3. **Certificados:** alumno sólo propio; docente sólo su universidad; admin todos, sujeto a confirmación
   funcional. Recomendación: esta regla inicial, comprobada también contra SQL Server.
4. **CSRF:** token obligatorio para toda acción autenticada y toda mutación pública. Recomendación:
   generado en sesión y agregado automáticamente por `valk.core.js`.

## 4. Criterios de aceptación propuestos

- Las 76 comprobaciones de caracterización permanecen verdes.
- Una acción desconocida retorna error controlado, no `500`.
- Un usuario anónimo no recibe `LoadAdmin` ni acciones de lectura/modificación protegidas.
- Login regenera el identificador sin perder perfil ni navegación.
- Logout invalida sesión y cookie.
- Acciones autenticadas/mutantes rechazan solicitudes sin CSRF.
- `DatosSesion`, `CleanCache` y `WDTest` no están disponibles públicamente.
- No se registran secretos, contraseñas, cookies ni datos clínicos.
- Ningún cambio de autorización de certificados se integra sin validación funcional.

## 5. Fuera de alcance de Etapa 1

- Composer y actualización general de dependencias.
- Refactor interno de Wiss.
- Nuevo formato JSON.
- Optimización de conexiones o caché.
- Rediseño de módulos.
- Cambio de procedures, SQL Server o modelo de datos.
- SPA, ORM, Redis, colas o microservicios.
