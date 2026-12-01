# Valk 1.1 · Revisión y migración SQL consolidada

**Estado:** candidata validada en laboratorio; no desplegada.  
**Paquete único:** `database/migrations/001_valk11_certificate_authorization.sql`  
**Versión instalada:** `1.1.0-certificate-authorization.1`

## 1. Evidencia y límites

- **Verificado:** el respaldo fue restaurado en tres escenarios Docker; la base restaurada usa nivel de compatibilidad 130. La instalación limpia, reejecución, fallo provocado, recuperación parcial, cinco procedimientos, relaciones y permisos mínimos pasaron.
- **Verificado:** el laboratorio ejecuta SQL Server 2019 `15.0.4500.2`; el respaldo original es de SQL Server 2016 (versión interna 852).
- **Inferencia técnica:** el paquete es compatible con SQL Server 2016 SP3 porque usa características disponibles en 2016 SP1 o anteriores (`CREATE OR ALTER`, `STRING_SPLIT`, `THROW`, `TRY_CONVERT`, `datetime2`) y exige compatibilidad 130.
- **Límite:** no se ejecutó contra la instancia productiva ni contra un motor 2016 SP3 real. Antes del despliegue se debe capturar `@@VERSION`, `compatibility_level`, permisos y definiciones efectivas sin alterar producción.

## 2. Evaluación crítica de la migración anterior

| Hallazgo | Evidencia anterior | Impacto | Corrección candidata |
|---|---|---|---|
| Recuperación parcial incompleta | Las dos tablas estaban dentro de un único `IF` sobre la tabla padre | Si la segunda creación fallaba, una reejecución la omitía | Cada tabla se reconcilia por separado; un estado padre-sin-hija es recuperable |
| Conjuntos no estrictos | `TRY_CONVERT` + `DISTINCT` descartaban texto inválido y duplicados | `1,abc` se convertía en `1`; `1,1` se aceptaba como `1` | Se valida alfabeto, separadores, cardinalidad, conversión y unicidad antes de mutar |
| Sin versión de esquema | No existía marcador | No era posible distinguir instalación completa de parcial | Propiedad extendida de base escrita sólo al final |
| Precondiciones implícitas | No se comprobaban motor, compatibilidad ni tablas legadas | Fallos tardíos y difíciles de diagnosticar | Preflight con errores 51100–51107 |
| Contrato previo no validado | Una tabla existente se aceptaba por nombre | Se podían instalar procedures sobre columnas o constraints incompatibles | Se comprueban columnas, tipos, nullabilidad, identidad, PK, UQ, CHECK y FK confiables |
| Transacciones sin `TRY/CATCH` | `Iniciar` y `Completar` abrían transacción y podían lanzar `THROW` | Dependencia de `XACT_ABORT` y menor claridad del estado de la conexión | Mutaciones con `TRY/CATCH`, rollback condicionado y rethrow |
| Revalidación incompleta al completar/descargar | No se exigían nuevamente tipo alumno y estado activo | Un cambio de estado podía conservar acceso | Se revalida actor, alumno, estado y universidad |
| Identificador opaco no restringido | `PublicId varchar(64)` aceptaba cualquier contenido | Desalineación con el contrato PHP de 32 caracteres hexadecimales | CHECK exacto de 32 caracteres hexadecimales minúsculos |

## 3. Modelo mínimo definitivo

Se mantienen exactamente las dos tablas y cinco procedimientos aprobados:

- `ValkCertificateDocument`: identidad lógica/física, actor, tipo, estado y tiempos del documento.
- `ValkCertificateDocumentUser`: conjunto exacto de alumnos incluido en cada documento.
- `spValk11_AutorizarUsuarios`: consulta set-based de existencia, alcance y vacunas.
- `spValk11_CertificadoIniciar`: revalidación y creación atómica en `Pending`.
- `spValk11_CertificadoCompletar`: revalidación, emisión legada y transición a `Ready`.
- `spValk11_CertificadoFallar`: compensación idempotente `Pending` → `Failed`.
- `spValk11_CertificadoDescargar`: resolución sólo para actor vigente y autorizado.

No se justifican más tablas, columnas o índices para los requisitos aprobados. El marcador de versión es una propiedad extendida de base y no una tercera tabla. No se incorporó auditoría genérica, retención, limpieza, historial de estados ni idempotencia de negocio entre solicitudes diferentes.

## 4. Transacciones, concurrencia y fallos entre SQL y PHP

Las altas del documento y sus alumnos son una transacción. La finalización bloquea el documento y revalida el alcance antes de insertar todas las emisiones legadas y dejarlo `Ready`. `Completar` y `Fallar` compiten por el mismo estado `Pending`; sólo una transición puede prevalecer.

El sistema de archivos no participa en la transacción SQL:

| Punto de fallo PHP/archivo | Estado esperado | Recuperación |
|---|---|---|
| Después de `Iniciar`, antes de crear el PDF | `Pending`, sin archivo | Marcar `Failed` mediante el flujo compensatorio; investigar pendientes antes de producción |
| Después de crear/renombrar PDF, antes de `Completar` | `Pending`, archivo no entregable por SQL | Marcar `Failed`; retirar manualmente el huérfano sólo con procedimiento operativo aprobado |
| Después de `Completar`, antes de responder al navegador | `Ready`, emisión registrada y copia en disco opcional | Si se conoce el identificador, descárgalo tras autorización. Si falta el archivo, se requiere la entrada de la sesión emisora. Una nueva generación puede crear otra emisión |
| Fallo SQL durante `Completar` | Rollback de emisiones y estado; documento sigue `Pending` | PHP invoca `Fallar`; si también falla, queda para conciliación manual |

No se promete rollback único entre DDL, datos y archivos. La recuperación del paquete SQL es *forward-fix*: ejecutar nuevamente el mismo archivo después de resolver la incompatibilidad reportada. No se borran tablas con emisiones.

## 5. Permisos

- **Cuenta de despliegue:** `sysadmin` o miembro de `db_owner`; el paquete se detiene en otro caso.
- **Cuenta de aplicación:** `CONNECT` y `EXECUTE` sobre la base o los cinco procedures. La cadena de propiedad `dbo` permite el DML interno sin `SELECT`, `INSERT`, `UPDATE` ni `DELETE` directos sobre las tablas nuevas.
- **Verificado localmente:** la cuenta de aplicación ejecuta el procedure y recibe error 229 al leer directamente `ValkCertificateDocument`.

En producción se debe confirmar que los objetos legados y nuevos conservan propietario `dbo`; si se rompe esa cadena, se requerirían permisos directos y el despliegue debe detenerse.

## 6. Pruebas ejecutadas

`tests/sql-migration.sh` usa exclusivamente `alto_tabancura_migration_qa`, restaura el `.bak`, elimina esa base temporal al terminar y comprueba:

1. instalación limpia y marcador final;
2. segunda ejecución sin duplicados;
3. conteos históricos de `Usuario`, `UsuarioVacuna` y `Certificado` sin cambios;
4. los cinco procedures, entrada inválida y duplicada;
5. constraints habilitadas y confiables;
6. `CONNECT`/`EXECUTE` sin lectura directa de tablas;
7. fallo real provocado por un trigger DDL de QA, ausencia de marcador y recuperación al reejecutar;
8. recuperación del estado parcial esperado: tabla padre creada, tabla hija y procedures ausentes.

La regresión PHP se ejecuta separadamente con `tests/run.sh`, `tests/security-contracts.sh`, `tests/certificate-authorization.sh` y `tests/certificate-concurrency.sh`.

**Resultado local del 2026-11-05:** 3/3 escenarios de migración SQL, 89/89 comprobaciones
funcionales, 39/39 controles de seguridad, 23/23 casos de autorización y 4/4 generaciones
concurrentes con identificadores y archivos únicos. La última prueba concurrente terminó en 138 ms.

## 7. Plan coordinado de despliegue

Estimación operativa: **45–90 minutos**, sin incluir tiempos del panel ni transferencia del respaldo. Supone acceso SQL con `db_owner`, respaldo verificable, ventana de mantenimiento y posibilidad de restaurar en una base alterna. Ruta crítica: preflight → respaldo → paquete → verificación SQL → publicación PHP → smoke test.

### Antes

- [ ] Congelar emisiones y registrar hora de inicio de ventana.
- [ ] Confirmar `@@VERSION` compatible con SQL Server 2016 SP3+ y `compatibility_level >= 130`.
- [ ] Comparar las definiciones de `Usuario`, `Sede`, `Certificado` y los siete objetos Valk; detenerse ante diferencias.
- [ ] Confirmar espacio, respaldo completo reciente y restauración probada fuera de producción.
- [ ] Confirmar cuenta de despliegue `db_owner` y cuenta de aplicación con `CONNECT`/`EXECUTE`.
- [ ] Guardar conteos de tablas legadas y comprobar que no haya una versión Valk distinta.
- [ ] Tener preparada la versión PHP correspondiente al mismo release; no activar PHP antes del SQL.

### Durante

- [ ] Ejecutar el archivo con `sqlcmd -b` contra la base explícita.
- [ ] Exigir salida `InstalledSchemaVersion = 1.1.0-certificate-authorization.1`.
- [ ] Verificar dos tablas, cinco procedures, FK/CHECK confiables y marcador.
- [ ] Reejecutar el paquete; debe terminar con la misma versión y sin duplicar objetos.
- [ ] Publicar PHP y ejecutar smoke tests por alumno, docente y administrador.
- [ ] Comprobar generación individual, múltiple, tabla, denegación cruzada y descarga autenticada.

### Recuperación

- Si el paquete falla antes del marcador, conservar el error, no publicar PHP y reejecutar el mismo paquete después de corregir la precondición.
- Si encuentra esquema incompatible o otra versión, detenerse: no renombrar, eliminar ni alterar manualmente objetos con datos.
- Si SQL quedó instalado pero PHP no fue publicado, los objetos son aditivos y el código anterior no los consume; mantener la ventana y corregir/publicar PHP o restaurar la base según la decisión operativa.
- Si PHP se publica y falla el smoke test, retirar esa publicación. No eliminar las tablas nuevas si contienen documentos; preservar evidencia y decidir entre forward-fix o restauración completa.
- Restaurar el backup sólo como operación coordinada: también revierte emisiones ocurridas después del backup y no revierte archivos por sí sola.

## 8. Riesgos y decisiones requeridas

| Riesgo causal | Prob. | Impacto | Respuesta / decisión |
|---|---:|---:|---|
| Si producción difiere del respaldo, el preflight puede detener la ventana | Media | Mayor | Capturar metadatos read-only antes; decidir reprogramar, no forzar |
| Si PHP falla después de crear el archivo, puede quedar archivo huérfano o `Pending` | Media | Moderado | Monitorizar estados y definir conciliación manual; la limpieza automática queda fuera |
| Si se restaura la base sin coordinar archivos, SQL y PDFs pueden divergir | Baja | Mayor | Restauración conjunta y decisión explícita de corte temporal |
| Si la cuenta rompe la cadena de propiedad, los procedures fallarán en runtime | Baja | Mayor | Probar con la cuenta real antes de publicar PHP |
| Si se genera de nuevo tras perder la respuesta de `Completar`, puede existir otra emisión válida | Baja | Moderado | Aceptar para 1.1 o aprobar idempotencia de negocio futura |

## 9. Fuera de alcance deliberado

- despliegue, merge o push;
- cambios al esquema legado o transformación de historia;
- auditoría genérica y nuevas tablas de log;
- retención, purga o regeneración de certificados;
- limpieza automática de `Pending` o archivos huérfanos;
- enlaces temporales, almacenamiento externo o nuevas dependencias;
- migración completa del resto de procedures históricos.
