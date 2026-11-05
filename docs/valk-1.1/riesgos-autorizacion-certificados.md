# Registro de riesgos — autorización de certificados
**Última revisión:** 2026-11-05

## Problemas materializados y estado local

| ID | Problema | Evidencia | Tratamiento propuesto |
|---|---|---|---|
| P-01 | El actor autenticado puede solicitar IDs ajenos | handlers y procedures usan objetivo del navegador | mitigado localmente; no desplegado |
| P-02 | La universidad docente es filtro manipulable | DOM y procedure aceptan `IdUniversidad` solicitado | mitigado localmente; filtro se deriva de sesión |
| P-03 | Descarga pública por nombre | Alphonse sirve `/o` sin sesión | mitigado localmente; ID opaco + sesión + SQL |
| P-04 | Registro/archivo pueden quedar parciales | inserción ocurre antes de `Output`; múltiple itera | mitigado localmente; Pending/Ready/Failed |

## DECISIONES REQUERIDAS (riesgos que no pueden esperar)

### R-01: Política histórica no definida
- Causa → evento → impacto: consolidados y tablas antiguas no identifican inequívocamente participantes
  → se intenta recuperar o migrar por nombre → un tercero podría recibir un documento ajeno.
- Probabilidad / Impacto: alta / crítico.
- Disparador: solicitud de recuperación o migración de un PDF histórico no asociado de forma completa.
- Opciones:
  A) reemitir desde alumnos autorizados y conservar el original aislado; costo operativo medio, riesgo bajo.
  B) implementar recuperación administrativa auditada de originales; costo técnico/operativo mayor.
- Recomendación del agente: A como predeterminado; B sólo con requisitos de conservación aprobados.
- **Decisión: PENDIENTE de Susana.**

### R-02: Consumidores externos de enlaces antiguos
- Causa → evento → impacto: `/o` fue público históricamente y no hay telemetría documentada → se exige
  sesión → enlaces enviados fuera del sistema dejan de funcionar.
- Probabilidad / Impacto: media / mayor; el impacto de mantenerlo es crítico para privacidad.
- Disparador: inventario o reclamo de un consumidor externo antes/durante despliegue.
- Opciones:
  A) denegar anónimos y aceptar ruptura de usos no aprobados.
  B) habilitar enlaces firmados con emisor, alcance, caducidad y revocación.
- Recomendación del agente: A por defecto; B sólo con caso institucional confirmado.
- **Decisión: PENDIENTE de Susana; D-08 prohíbe acceso anónimo mientras no exista evidencia nueva.**

### R-03: Orden incorrecto de despliegue
- Causa → evento → impacto: PHP depende de tablas/procedures nuevos → se publica PHP antes de SQL →
  generación y descarga fallan con respuestas controladas 404/500.
- Probabilidad / Impacto: media / mayor.
- Disparador: ventana productiva sin checklist y verificación SQL previa.
- Opciones:
  A) migración SQL, prueba reversible y luego PHP; agrega 20–40 minutos a la ventana.
  B) publicar todo simultáneamente sin gate; menor tiempo, mayor riesgo.
- Recomendación del agente: A, según el plan versionado.
- **Decisión: PENDIENTE del responsable del despliegue antes de producción.**

### R-04: Proceso interrumpido deja Pending y archivo huérfano
- Causa → evento → impacto: el proceso muere después del rename y antes de completar SQL → queda archivo
  físico no descargable y fila `Pending` → aumenta almacenamiento y exige reconciliación manual.
- Probabilidad / Impacto: media / mayor.
- Disparador: existencia de un `Pending` más antiguo que el timeout operacional acordado.
- Opciones:
  A) aceptar temporalmente y crear reporte/reconciliación antes de producción; costo bajo-medio.
  B) agregar job automático de limpieza ahora; costo mayor y política de retención aún no aprobada.
- Recomendación del agente: A; no borrar automáticamente hasta que Susana defina conservación.
- **Decisión: PENDIENTE de Susana para automatizar limpieza.**

## Riesgos activos monitoreados

| ID | Riesgo (causa→evento→impacto) | Prob. | Impacto | Disparador | Mitigación en curso | Dueño |
|---|---|---:|---|---|---|---|
| R-05 | cambio de alcance durante generación → emisión fuera de alcance | baja | mayor | revalidación SQL falla | transacción y revalidación al completar | operación Alto Tabancura |
| R-06 | conjuntos muy grandes → PDF/SQL supera timeout → `Failed` | media | mayor | tiempos o memoria superan umbral productivo | medir volumen real antes de producción | operación Alto Tabancura |
| R-07 | consumidor SQL lee `Certificado.URL` como URL pública → integración falla | media | mayor | inventario detecta consultas externas | verificar consumidores; documentar nuevo significado | Susana/operación |
| R-08 | base productiva difiere del backup → migración falla | media | mayor | preflight encuentra schema distinto | backup + validación de objetos/columnas | responsable despliegue |

## Riesgos aceptados

| ID | Riesgo | Aceptado por | Fecha | Condición de revisión |
|---|---|---|---|---|
| R-A01 | Los enlaces anónimos dejan de funcionar | Álvaro Vargas | 2026-11-05 | evidencia de consumidor legítimo o caso formal de enlace firmado |

## Cerrados / materializados

Los problemas P-01 a P-04 están mitigados sólo en la rama y el laboratorio; siguen materializados en
cualquier despliegue que aún ejecute la versión anterior.
