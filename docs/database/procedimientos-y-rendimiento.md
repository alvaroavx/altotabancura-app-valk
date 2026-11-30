# Procedimientos almacenados y rendimiento

## Inventario y consumidores

La línea base contiene 38 procedimientos: 31 de aplicación y 7 de soporte de diagramas. Parámetros exactos, dependencias y hashes están en `database/baseline/manifest/{parameters,dependencies,modules}.tsv`.

| Familia | Procedimientos | Operación/tablas principales | Consumidor PHP | Uso observado |
|---|---|---|---|---|
| Carrera | `spSel_Carrera`, `spSel_CarreraBySede`, `spIns_Carrera`, `spDel_Carrera` | CRUD lógico; Carrera, Usuario, Sede | `cCarrera.php`; `cVacuna.php` llama por error `spSel_Carrera` | admin/consultas |
| Sede | `spSel_Sede`, `spSel_SedeByUniversidad`, `spSel_SedeByCarrera`, `spIns_Sede`, `spDel_Sede` | CRUD lógico; Sede, Universidad, Usuario | `cSede.php` | admin/filtros |
| Universidad | `spSel_Universidad`, `spSel_UniversidadSedes`, `spIns_Universidad`, `spDel_Universidad` | CRUD lógico y jerarquía | `cUniversidad.php` | admin/filtros |
| Vacuna | `spSel_Vacuna`, `spSel_VacunaUltima`, `spIns_Vacuna`, `spDel_Vacuna`, `spIns_UsuarioVacuna`, `spDel_UsuarioVacuna` | catálogo y registro clínico; Vacuna/UsuarioVacuna | `cVacuna.php` | admin/ficha |
| Usuario | `spSel_Usuario`, `spSel_Usuario_Paginado`, `spSel_Usuario_Total`, `spSel_Docente`, `spSel_Usuario_Rut`, `spIns_Usuario`, `spDel_Usuario` | búsqueda, conteo, autenticación administrativa y CRUD | `cUsuario.php` | alta en listados/login |
| Certificado | `spSel_Usuario_Certificado`, `spSel_Usuario_CertificadoTabla`, `spSel_Usuario_Vacunas`, `spIns_Certificado` | datos de emisión y registro; Usuario, UsuarioVacuna, Certificado | `cUsuario.php`, `xCertificado.php` | cada emisión |
| Login | `spRec_Usuario_Autentificar` | lectura de Usuario/Sede/Universidad y comparación SHA-1 | Valk `UsuarioAutentificar` | cada login |
| Diagramas | `sp_alterdiagram`, `sp_creatediagram`, `sp_dropdiagram`, `sp_helpdiagramdefinition`, `sp_helpdiagrams`, `sp_renamediagram`, `sp_upgraddiagrams` | `sysdiagrams` | sin consumidor PHP conocido | herramienta SQL |

No hay llamadas PHP conocidas a los procedimientos de diagramas. Las referencias `spRec_Neodoc_*` en `cNeodoc.php` no tienen definiciones en esta base: son código genérico/no operativo, no objetos omitidos de la extracción.

## Medición local sobre historia restaurada

Fecha: 2026-11-09. SQL Server 2019 CU32, base con compatibilidad 130; caché no limpiada, una ejecución diagnóstica, sin carga concurrente. Las cifras sirven para priorizar, no como SLA.

| Caso | Evidencia `STATISTICS IO/TIME` | Clasificación |
|---|---|---|
| paginado texto `a`, sin fecha | `UsuarioVacuna` 984 lecturas, `Usuario` 421; 89 ms CPU/96 ms | problema probable |
| conteo equivalente | `UsuarioVacuna` 984 lecturas; 58 ms CPU/62 ms | problema probable y trabajo duplicado |
| paginado con rango 2015–2017 | `UsuarioVacuna` 41.379 lecturas y 13.395 scans; `Usuario` 122.046; ~594 ms CPU/712 ms | problema demostrado |
| búsqueda de RUT inexistente | scan de `Usuario`, 1.474 lecturas; ~4.961 ms CPU/6.652 ms | problema demostrado |
| vacunas por alumno | 5 lecturas en `UsuarioVacuna`, 4 en `Vacuna`; ~2 ms | sin cuello demostrado |
| ficha de certificado | 3 lecturas en `Usuario` y 2 por catálogo; ~3–4 ms | sin cuello demostrado |
| tabla de certificado | 5 lecturas en `UsuarioVacuna`; ~2–3 ms | sin cuello demostrado |
| login inexistente | scan de `Usuario`, 421 lecturas; ~24 ms CPU/25 ms | problema demostrado de sargabilidad |

## Causas verificadas y ranking

1. **RUT:** `WHERE U.Rut = dbo.Fn_FormatearRut(@Rut)` no tiene índice sobre `Rut`; la medición demostró scan y 6,6 s. Medir primero una reescritura con parámetro normalizado y un índice candidato en clon.
2. **Paginado con fecha:** múltiples joins sobre tablas variables, búsquedas `%texto%`, funciones `REPLACE` sobre columnas y subconsulta sobre `UsuarioVacuna` multiplican trabajo. Capturar plan real y comparar una variante equivalente sobre datos restaurados.
3. **Login:** `LOWER(U.Username)` invalida el acceso directo al índice `IX_Usuario(Username)` bajo la collation ya insensible a mayúsculas. Probar predicado directo conservando semántica y medir lecturas.
4. **Paginado/conteo:** ambos repiten la búsqueda completa; `FETCH NEXT (@TamanoPagina - 1)` devuelve uno menos que el tamaño solicitado y es contrato funcional, no optimización automática.
5. **Fecha:** sólo existe índice por `UsuarioVacuna.IdUsuario`; un índice con fecha puede ayudar, pero no se propone todavía porque debe validarse con plan, distribución y costo de escritura.

No se modificaron procedimientos ni índices. Toda optimización posterior debe conservar firma, columnas, orden contractual y efectos laterales, y comparar IO, CPU, duración, plan, memoria y resultados sobre la misma copia.

