# Plan: optimización incremental de procedimientos SQL
**Fecha del plan:** 2026-11-09 | **Versión:** 1.0 | **Estado:** borrador para aprobación de Álvaro Vargas

## Resumen ejecutivo (máx. 4 líneas)
Se propone optimizar primero RUT, paginación con fecha y login, sin cambiar contratos PHP. El rango total es 4 / 7 / 12 días hábiles de una persona con experiencia SQL Server. El riesgo principal es alterar resultados u ordenamientos heredados. La decisión pendiente es autorizar una etapa separada de optimización y la eventual lectura de metadatos productivos.

## Supuestos

1. Una persona puede trabajar de forma sostenida en laboratorio; si la capacidad es parcial, el calendario se desplaza proporcionalmente.
2. El respaldo representa volumen/distribución suficientes; si producción difiere, las conclusiones deben revalidarse.
3. Firmas, columnas, orden y efectos laterales quedan congelados; un cambio funcional abre alcance y reestimación.
4. No se ejecutan benchmarks de carga en producción; si se exige evidencia productiva, se diseña una observación read-only separada.

## Fases y tareas

| # | Tarea | Entregable verificable | Depende de | Estimación (opt/prob/pes) | Ruta crítica |
|---|---|---|---|---|---|
| 1 | Congelar corpus y resultados | fixtures, consultas y checksums repetibles | aprobación | 0,5 / 1 / 2 días | sí |
| 2 | Capturar planes reales de RUT, fecha y login | planes, IO/CPU/memoria de referencia | 1 | 0,5 / 1 / 2 días | sí |
| 3 | Prototipar variantes sin tocar baseline | scripts candidatos en clon | 2 | 1 / 2 / 4 días | sí |
| 4 | Comparar contratos y concurrencia | resultados idénticos y medición antes/después | 3 | 1 / 2 / 3 días | sí |
| 5 | Diseñar migración reversible | paquete separado, preflight y rollback/forward-fix | 4 | 0,5 / 1 / 1 día | no |

## Dependencias externas

| Dependencia | Responsable externo | Fecha límite | Plan B |
|---|---|---|---|
| confirmar deriva de producción | operador SmarterASP/Álvaro | antes de release | mantener cambios sólo en laboratorio |
| aprobar contratos funcionales | Alto Tabancura/Álvaro | antes de fase 3 | no alterar procedimientos |
| capacidad DBA/desarrollador | Álvaro | al iniciar | reprogramar; no inventar paralelismo |

## Hitos

| Hito | Criterio de cumplimiento | Fecha probable |
|---|---|---|
| referencia congelada | resultados y métricas reproducibles | día 2 desde aprobación |
| candidatos validados | igualdad funcional + mejora medida | día 6 desde aprobación |
| paquete revisable | migración y recuperación documentadas | día 7 desde aprobación |

## Decisiones que requiere el jefe de proyecto

- Aprobar o rechazar esta etapa separada; recomendación: aprobar después de cerrar la liberación Valk 1.1.
- Confirmar si el bug `FETCH NEXT (@TamanoPagina - 1)` se conserva por compatibilidad o se trata como cambio funcional.
- Autorizar, llegado el momento, consultas read-only de metadatos/planes productivos; recomendación: sólo si el respaldo difiere o las métricas locales no explican el incidente real.

