# Línea base original

Extracción de la base histórica previa a Valk 1.1: 10 tablas, 38 procedimientos, 4 funciones, 12 claves foráneas, 9 claves primarias, una restricción única, 5 defaults y 3 índices no asociados a claves.

Los 7 procedimientos `sp_*diagram*`, `fn_diagramobjects`, `sysdiagrams` y sus propiedades pertenecen al soporte de diagramas de SQL Server y se conservan por fidelidad. `UsuarioVacuna` no tiene PK ni restricción única en el original; no se corrigió aquí. Las definiciones literales viven separadas por objeto y sus hashes normalizados están en `manifest/modules.tsv`.

Los scripts `database-extract-baseline.sh` y `database-inventory.sh` sólo aceptan una fuente local cuyo nombre comience por `alto_tabancura_disposable_` y rechazan una fuente que ya contenga objetos Valk 1.1.

