# Informe de reconstrucción reproducible

## Conclusión

Se reconstruyó y versionó la línea base original desde una base vacía. La comparación automatizada declaró equivalencia estructural con la restauración local. No se consultó ni modificó producción.

## Hechos verificados

- Referencia: SQL Server 2016 interno (backup version 852), compatibilidad 130, collation `Modern_Spanish_CI_AS`, recovery SIMPLE.
- Inventario: 10 tablas, 38 procedimientos, 4 funciones, 12 FKs, 9 PK, 1 única, 5 defaults y 3 índices no-clave.
- Ausentes: vistas, UDT, secuencias, sinónimos, módulos cifrados, checks originales, triggers y full-text.
- Se preservó deliberadamente `UsuarioVacuna` sin PK/unique y el soporte de diagramas.
- Seeds: 3 estados, 3 perfiles y un escenario ficticio de dos universidades, sedes, carreras, docentes y alumnos; ninguna fila histórica.
- Permiso local mínimo: `CONNECT` y `EXECUTE`.

## Evidencia de estados

**Estado A:** rebuild `baseline`, contratos SQL y smoke aislado con código `codex/valk-1.1-stage1`: login, ficha, generación y descarga PDF aprobados.

**Estado B:** rebuild `valk11`, migración aplicada y reejecutada; regresión de los cinco procedimientos aprobada. Con PHP 8.5.12: 89/89 funcionales, 39/39 seguridad, 23/23 autorización horizontal y 4/4 generaciones concurrentes (146 ms en esa corrida).

La fidelidad compara metadatos y módulos normalizando sólo finales de línea/espacios finales. Los datos se comparan por contratos estructurales y casos ficticios, no fila a fila contra historia.

## Límite de evidencia

Esto prueba el laboratorio local, no SmarterASP ni producción. Antes de liberar debe ejecutarse una consulta de metadatos de sólo lectura autorizada para detectar deriva entre producción y el respaldo. Si difiere, detener la ventana y decidir cómo incorporar la diferencia; no inferirla.

## Migración única

La autenticación y las optimizaciones quedan fuera de `001_valk11_certificate_authorization.sql`. Incluirlas ahora mezclaría cambios funcionales no aprobados con el paquete de autorización. La candidata sigue transformando A en B y requiere SQL primero, PHP después, validación y forward-fix según D-10.

