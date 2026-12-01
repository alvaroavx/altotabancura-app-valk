# Valk 1.1

Esta carpeta conserva la investigación y las decisiones de la evolución incremental de Valk.

## Estado

| Etapa | Estado | Evidencia |
|---|---|---|
| 0 · Caracterización y contratos | completada en la rama de trabajo | [Informe de caracterización](etapa-0-caracterizacion.md) |
| 1 · Seguridad del núcleo | completada en rama local; pendiente de revisión | [Informe de cierre](etapa-1-seguridad.md) |
| 1.5 · Autorización de certificados | implementada y validada localmente; no desplegada | [Informe de implementación](etapa-1-5-implementacion.md) |
| 1.5 · Migración SQL consolidada | candidata validada en laboratorio; no desplegada | [Revisión y paquete de producción](migracion-sql-consolidada.md) |
| 2 · Robustez y confiabilidad | no iniciada | — |
| 3 · Rendimiento y escalabilidad | no iniciada | — |
| 4 · Experiencia de desarrollo | no iniciada | — |
| 5 · Validación | no iniciada | — |

## Regla de evidencia

- **Verificado:** observado en el código o mediante el laboratorio Docker local.
- **Inferido:** intención reconstruida desde UI, nombres y consumidores; puede depender de procedimientos almacenados.
- **Recomendación:** diseño propuesto, todavía no implementado.

La validación local no demuestra comportamiento de producción. No se copiaron credenciales, datos
clínicos ni respuestas con información personal a esta documentación.

## Evidencia de Etapa 1

- [Matriz completa de acciones](matriz-acciones.md)
- [Investigación de autorización de certificados](autorizacion-certificados.md)
- [Diseño de autorización de certificados](etapa-1-5-autorizacion-certificados.md)
- [Implementación de autorización de certificados](etapa-1-5-implementacion.md)
- [Revisión y migración SQL consolidada](migracion-sql-consolidada.md)
- [Pruebas propuestas](pruebas-autorizacion-certificados.md)
- [Plan incremental](plan-implementacion-autorizacion-certificados.md)
- [Registro de riesgos](riesgos-autorizacion-certificados.md)
- [Propuesta técnica original](propuesta-etapa-1.md)
- [Preparación de liberación productiva](liberacion-productiva.md) y [preflight SQL de solo lectura](preflight-sql.sql).
- [Validación productiva previa y preparación del artefacto](validacion-previa.md).
- [Preparación de la candidata y ensayo en SmarterASP](ensayo-smarterasp.md).
