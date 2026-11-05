# Plan: autorización horizontal de certificados
**Fecha del plan:** 2026-11-02 | **Versión:** 1.0 actualizada 2026-11-05 | **Estado:** bloques A–E ejecutados localmente

## Resumen ejecutivo

Implementación incremental propuesta después de aprobar alcance por perfil y descarga. El esfuerzo se
expresa en jornadas-persona, no en fechas: no se informó capacidad. Riesgo principal: asegurar
históricos y consolidados sin romper usos legítimos ni dejar emisiones parciales.

## Supuestos

1. Etapa 1 sigue en 89/89 y 39/39; una regresión detiene el bloque afectado.
2. La institución decide alcance de docente/admin y compartición antes de construir políticas.
3. SQL Server local permite crear fixtures y probar procedures nuevos; producción no se toca en desarrollo.
4. Se conserva PHP 8.5.12, `/g`, `rawdata`, la UX y el formato PDF.
5. Una jornada-persona mide esfuerzo, no duración calendario ni dedicación disponible.
6. No hay consumidores externos documentados de `/o`; si aparecen, se reestima migración.

## Fases y tareas

| # | Tarea | Entregable verificable | Depende de | Estimación (opt/prob/pes) | Ruta crítica |
|---|---|---|---|---:|:---:|
| 1 | Aprobar matriz funcional | alumno/docente/admin/anónimo resueltos por operación | — | 0,5 / 1 / 2 | sí |
| 2 | Crear fixtures A/B y pruebas rojas | casos AC-01–AC-23 reproducibles sin datos reales | 1 | 1 / 2 / 4 | sí |
| 3 | Implementar política PHP | authorizers bloquean objetivo/lista antes del handler | 2 | 1 / 2 / 4 | sí |
| 4 | Implementar consultas SQL autorizadas | actor+objetivo/conjunto y listado acotado probados | 2,3 | 2 / 4 / 7 | sí |
| 5 | Hacer generación atómica | lista mixta/fallo no deja emisión o archivo parcial | 4 | 2 / 4 / 7 | sí |
| 6 | Incorporar identidad de archivo | archivo N:M, actor y estados Pending/Ready/Failed | 4 | 2 / 4 / 7 | sí |
| 7 | Mediar descarga en Valk | anónimo/tercero rechazado; legítimo conserva PDF | 5,6 | 1,5 / 3 / 5 | sí |
| 8 | Tratar históricos | inventario, mapeo y política para individual/múltiple/tabla | 1,6,7 | 2 / 4 / 8 | sí |
| 9 | Validar compatibilidad y operación | suites completas, concurrencia y rollback documentados | 7,8 | 1 / 2 / 4 | sí |
| 10 | Preparar despliegue reversible | migración, backup, rollback y smoke test; sin ejecutar | 9 | 1 / 2 / 4 | no |

Rango total orientativo: **13 / 28 / 52 jornadas-persona**. No equivale a plazo hasta conocer equipo,
dedicación y ventana SQL.

## Dependencias externas

| Dependencia | Responsable externo | Fecha límite | Plan B |
|---|---|---|---|
| Alcance docente/admin | Álvaro Vargas + responsable funcional clínica | antes de fase 2 | no implementar reglas; mantener rama de diseño |
| Política de enlaces anónimos | Álvaro Vargas + responsable privacidad/operación | antes de fase 6 | descarga autenticada sin compartición |
| Necesidad de históricos | responsable funcional clínica | antes de fase 8 | conservar archivos aislados y permitir sólo reemisión autorizada |
| Ventana/método de migración SQL | operador SmarterASP | antes de fase 10 | script idempotente preparado; sin despliegue |
| Capacidad del equipo | Álvaro Vargas | antes de asignar fechas | mantener estimación en esfuerzo, no calendario |

## Hitos

| Hito | Criterio de cumplimiento | Fecha probable |
|---|---|---|
| H1 · Política aprobada | D-08 registra alumno/docente/admin/anónimo | completado localmente 2026-11-05 |
| H2 · Autorización de generación | AC-01–AC-15 verdes y baseline intacta | completado localmente 2026-11-05 |
| H3 · Descarga segura | AC-16–AC-23 verdes, sin acceso directo | completado localmente 2026-11-05 |
| H4 · Release candidata | suites, migración y rollback revisados | pendiente de revisión humana; no autoriza despliegue |

## Decisiones funcionales cerradas

- D-08 fijó docente a universidad completa, administrador global, descarga siempre autenticada y
  rechazo atómico de listas mixtas.
- Continúan pendientes de Susana la conservación, reemisión, recuperación administrativa y existencia
  de consumidores externos de documentos históricos.

## Plan de despliegue y rollback (no ejecutado)

### Supuestos de operación

1. Existe respaldo verificado de la base inmediatamente anterior a la ventana.
2. SmarterASP permite ejecutar el script con una cuenta DDL separada del usuario de runtime.
3. La versión PHP desplegada es 8.5 y `APP_OUTPUT_DIR` apunta a un directorio escribible no público.
4. No se despliega si Susana confirma un consumidor externo crítico de enlaces anónimos sin acordar transición.

### Secuencia

| # | Tarea | Evidencia de término | Estimación opt/prob/pes | Ruta crítica |
|---|---|---|---:|:---:|
| 1 | Capturar respaldo y conteos | backup restaurable y conteos base | 15 / 30 / 60 min | sí |
| 2 | Activar ventana de mantenimiento | generación detenida; lectura controlada | 5 / 10 / 20 min | sí |
| 3 | Ejecutar migración SQL | tablas, constraints y 5 procedures presentes | 5 / 15 / 30 min | sí |
| 4 | Probar procedures con transacción reversible | alumno/docente/admin devuelven alcance esperado | 10 / 20 / 40 min | sí |
| 5 | Publicar `src/` de la rama aprobada | hash/versión de artefacto registrados | 10 / 20 / 40 min | sí |
| 6 | Ejecutar smoke autenticado | propio 200, ajeno bloqueado, anónimo 401, PDF válido | 15 / 30 / 60 min | sí |
| 7 | Cerrar mantenimiento y observar | errores 5xx y tiempos dentro de umbral | 15 / 30 / 60 min | no |

### Rollback

- Si falla la migración antes del despliegue PHP: revertir la transacción/script, mantener la versión
  anterior y analizar fuera de ventana.
- Si falla PHP después de migrar: volver al artefacto anterior; las tablas/procedures aditivos pueden
  permanecer sin afectar el runtime viejo. Esto reabre temporalmente la descarga pública histórica y
  requiere aceptación explícita del incidente de seguridad; la opción recomendada es mantenimiento y
  corrección forward.
- No eliminar `ValkCertificateDocument*` si existen emisiones nuevas: hacerlo perdería trazabilidad.
- Si el directorio no es escribible: mantener mantenimiento, corregir permisos y reintentar; no marcar
  documentos manualmente como `Ready`.

### Gate de salida

No desplegar con migración parcial, suite horizontal fallida, `APP_OUTPUT_DIR` público, usuario SQL sin
`EXECUTE`, consumidores externos no resueltos o ausencia de respaldo restaurable.
