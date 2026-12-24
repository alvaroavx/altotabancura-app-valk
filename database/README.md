# Base de datos de Alto Tabancura

Esta carpeta permite reconstruir localmente la base original sin usar el respaldo histórico.

## Estados soportados

- **A — original:** `./scripts/database-rebuild.sh alto_tabancura_disposable_original baseline`
- **B — Valk 1.1:** `./scripts/database-rebuild.sh alto_tabancura_disposable_valk11 valk11`

El nombre debe comenzar con `alto_tabancura_disposable_`. El instalador rechaza bases existentes. La eliminación exige repetir literalmente el nombre:

```bash
./scripts/database-drop-disposable.sh alto_tabancura_disposable_original \
  --confirm-drop=alto_tabancura_disposable_original
```

## Orden de instalación

1. `baseline/schema/001_tables.sql`
2. claves foráneas e índices
3. funciones y procedimientos
4. propiedades extendidas y permisos mínimos
5. `seeds/001_structural.sql` y `seeds/002_fixtures.sql`
6. contratos de `tests/baseline_contracts.sql`
7. opcionalmente, `migrations/001_valk11_certificate_authorization.sql`
8. opcionalmente, `migrations/002_rendimiento_consultas.sql` (índices y consultas; reversa en `002_rendimiento_consultas_reversa.sql`)
9. opcionalmente, `migrations/003_correccion_busqueda.sql` (páginas completas y búsqueda por todas las palabras; se revierte ejecutando otra vez la 002)

`baseline/manifest/` contiene inventarios verificables extraídos de catálogos SQL Server. No hay vistas, tipos definidos por usuario, secuencias, sinónimos, triggers de base, módulos cifrados ni full-text en la referencia restaurada.

## Fidelidad y respaldo

La comparación contra una restauración local se ejecuta con:

```bash
./scripts/database-compare-schema.sh \
  alto_tabancura_disposable_extract \
  alto_tabancura_disposable_original
```

Compara configuración, objetos, columnas, identidades, defaults, claves, FKs, índices, parámetros, propiedades y definiciones normalizadas de módulos. Ignora sólo CRLF/LF y espacios finales. Los seeds son ficticios y deliberadamente no reproducen datos históricos.

El `.bak` sigue siendo la alternativa para reproducir historia. Debe permanecer en `data/`, fuera de Git, y nunca es requisito del rebuild.

## Seguridad operacional

- Sólo `APP_ENV=local`.
- No se sobreescribe ni elimina una base implícitamente.
- La cuenta de aplicación obtiene `CONNECT` y `EXECUTE`, no lectura directa general.
- Las contraseñas de fixtures llegan como variables SQLCMD y no dependen del RUT.
- No ejecutar estos scripts contra producción.

