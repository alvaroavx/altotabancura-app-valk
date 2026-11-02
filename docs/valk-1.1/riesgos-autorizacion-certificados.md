# Registro de riesgos — autorización de certificados
**Última revisión:** 2026-11-02

## Problemas materializados

| ID | Problema | Evidencia | Tratamiento propuesto |
|---|---|---|---|
| P-01 | El actor autenticado puede solicitar IDs ajenos | handlers y procedures usan objetivo del navegador | authorizer + SQL actor/objetivo |
| P-02 | La universidad docente es filtro manipulable | DOM y procedure aceptan `IdUniversidad` solicitado | derivar alcance desde actor en SQL |
| P-03 | Descarga pública por nombre | Alphonse sirve `/o` sin sesión | mediador autenticado |
| P-04 | Registro/archivo pueden quedar parciales | inserción ocurre antes de `Output`; múltiple itera | archivo con estados + procedure transaccional |

## DECISIONES REQUERIDAS (riesgos que no pueden esperar)

### R-01: Alcance institucional incorrecto
- Causa → evento → impacto: el modelo asigna una sede a cada actor pero la UI sugiere reglas distintas
  → se implementa universidad/global sin ratificación → se bloquea trabajo legítimo o se exponen datos.
- Probabilidad / Impacto: alta / crítico.
- Disparador: inicio de implementación de authorizers.
- Opciones:
  A) confirmar universidad completa para docente y global para admin; costo funcional bajo.
  B) modelar alcance explícito por actor/sede/carrera; mayor cambio SQL y administrativo.
- Recomendación del agente: confirmar actores reales; usar B si existe más de un tipo de administrador.
- **Decisión: PENDIENTE de Álvaro Vargas y responsable funcional clínica.**

### R-02: Romper una compartición anónima desconocida
- Causa → evento → impacto: `/o` fue público históricamente y no hay telemetría documentada → se exige
  sesión → enlaces enviados fuera del sistema dejan de funcionar.
- Probabilidad / Impacto: media / mayor; el impacto de mantenerlo es crítico para privacidad.
- Disparador: retirar entrega directa de `/o`.
- Opciones:
  A) denegar anónimos y aceptar ruptura de usos no aprobados.
  B) habilitar enlaces firmados con emisor, alcance, caducidad y revocación.
- Recomendación del agente: A por defecto; B sólo con caso institucional confirmado.
- **Decisión: PENDIENTE de Álvaro Vargas y responsable funcional/privacidad.**

### R-03: Históricos sin propietario de archivo suficiente
- Causa → evento → impacto: URL no única y tabla sin registro → migración infiere mal participantes →
  tercero recibe un consolidado ajeno o se pierde acceso legítimo.
- Probabilidad / Impacto: alta / crítico.
- Disparador: primer inventario/migración de archivos existentes.
- Opciones:
  A) mapear sólo evidencia inequívoca y poner el resto en cuarentena/reemisión.
  B) conservar acceso global administrativo a no mapeados.
- Recomendación del agente: A; B sólo para recuperación manual auditada.
- **Decisión: PENDIENTE de Álvaro Vargas y responsable funcional clínica.**

### R-04: Inconsistencia entre SQL y filesystem
- Causa → evento → impacto: no hay transacción distribuida → falla entre registro y movimiento → fila sin
  PDF o PDF sin auditoría.
- Probabilidad / Impacto: media / mayor.
- Disparador: diseño de persistence del archivo.
- Opciones:
  A) estado Pending/Ready/Failed + compensación; costo medio.
  B) mejor esfuerzo sin estado; costo bajo y deuda operativa alta.
- Recomendación del agente: A.
- **Decisión: PENDIENTE de Álvaro Vargas al aprobar el esquema.**

## Riesgos activos monitoreados

| ID | Riesgo (causa→evento→impacto) | Prob. | Impacto | Disparador | Mitigación en curso | Dueño |
|---|---|---:|---|---|---|---|
| R-05 | nombre predecible/colisión → sobrescritura → descarga equivocada | alta | crítico | generación concurrente | ID y nombre opacos | por asignar |
| R-06 | sin índice por URL/usuario → mediación escanea 159k+ filas → latencia | media | mayor | plan con scan o p95 degradado | índices medidos en copia local | por asignar |
| R-07 | pertenencia cambia entre autorización e inserción → TOCTOU → emisión fuera de alcance | media | mayor | policy y registro en llamadas distintas | revalidar en procedure de emisión | por asignar |
| R-08 | lista de cientos provoca N consultas → carga SQL → timeouts | alta | mayor | una query por alumno | autorización set-based | por asignar |
| R-09 | respuesta 403 revela existencia → enumeración → fuga lateral | media | mayor | diferencias observables | política uniforme 403/404 y pruebas | por asignar |

## Riesgos aceptados

Ninguno. La Etapa 1.5 no autoriza aceptación de riesgo.

## Cerrados / materializados

Los defectos P-01 a P-04 ya existen y se registran como problemas, no como riesgos futuros.
