# Plan: autorización horizontal de certificados
**Fecha del plan:** 2026-11-02 | **Versión:** 0.1 | **Estado:** borrador; requiere decisiones institucionales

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
| H1 · Política aprobada | decisiones 1–4 del informe firmadas | sin fecha; depende de responsable funcional |
| H2 · Autorización de generación | AC-01–AC-15 verdes y baseline intacta | sin fecha; capacidad no informada |
| H3 · Descarga segura | AC-16–AC-23 verdes, sin acceso directo | sin fecha; depende de H2 y esquema |
| H4 · Release candidata | suites, migración y rollback revisados | sin fecha; no autoriza despliegue |

## Decisiones que requiere el jefe de proyecto

- **Alcance docente:** universidad completa vs. sede/carrera. Recomendación: universidad completa sólo
  si la clínica confirma que una cuenta representa a toda la institución.
- **Alcance admin:** global vs. institucional. Recomendación: global únicamente para personal clínica
  identificado; si existen admins universitarios, crear perfil/alcance distinto.
- **Descarga anónima:** prohibir vs. enlaces firmados. Recomendación: prohibir inicialmente; agregar
  firma sólo con caso de negocio y caducidad definidos.
- **Históricos:** migrar vs. reemitir. Recomendación: mapear lo demostrable, poner en cuarentena tablas
  sin asociación y reemitir bajo autorización.
- **Lista mixta:** rechazo atómico vs. filtrado. Recomendación: rechazo atómico para trazabilidad.
