# Registro de riesgos

| Riesgo (causa → evento → impacto) | Prob. | Impacto | Respuesta / señal | Decisión requerida |
|---|---:|---:|---|---|
| respaldo no idéntico a producción → deriva de objetos → migración falla | media | crítico | comparar metadatos read-only antes de ventana; detener ante diferencia | autorizar lectura productiva |
| clave derivada del RUT → credencial deducible → acceso a datos clínicos | alta/materializado | crítico | aprobar cambio de activación, hash y límites | política institucional |
| optimización sin plan medido → cambia resultados/orden → regresión PHP | media | alto | clon, plan real, IO y comparación de resultados | aprobar etapa separada |
| DDL y archivos no son atómicos → PHP falla tras SQL → versión mixta | media | alto | SQL primero, smoke, rollback de aplicación y forward-fix SQL | ventana coordinada |
| cuenta de despliegue insuficiente → paquete parcial → indisponibilidad | media | alto | preflight de permisos y ensayo limpio | confirmar rol temporal |
| fixtures se ejecutan fuera de local → datos ficticios contaminan ambiente | baja | alto | scripts exigen `APP_ENV=local` y nombres desechables | ninguna mientras se conserve guardia |

Problema actual separado del riesgo: SHA-1 sin sal y primeros cuatro dígitos ya están implementados; no deben describirse como posibilidad futura.

