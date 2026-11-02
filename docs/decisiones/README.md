# Registro de decisiones

| ID | Decisión | Fecha | Estado |
|---|---|---|---|
| D-01 | Adoptar PHP 8.5 como runtime soportado | 2026-10-29 | vigente |
| D-02 | Evolucionar Valk incrementalmente y gobernar el trabajo por etapas | 2026-11-02 | vigente |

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
