# Base de datos

| Carpeta | Contenido |
|---|---|
| `baseline/` | Esquema, funciones y procedimientos originales |
| `migrations/` | Cambios posteriores, en orden |
| `seeds/` | Estados, perfiles y datos ficticios |
| `tests/` | Contratos del esquema y regresión de certificados |

La definición vigente de un procedimiento es la de la **última** migración que lo toca; si ninguna lo toca, la de `baseline/`.

## Migraciones

Las tres están instaladas en producción. Se ejecutan como `db_owner`, en orden, y se pueden repetir **en ese mismo orden**.

| Migración | Qué instala | Reversa |
|---|---|---|
| `001_valk11_certificate_authorization.sql` | Autorización y registro de certificados: dos tablas y cinco procedimientos | No tiene |
| `002_rendimiento_consultas.sql` | Seis índices, `Fn_PatronBusqueda` y consultas más rápidas | `002_rendimiento_consultas_reversa.sql` |
| `003_correccion_busqueda.sql` | Páginas completas y búsqueda por todas las palabras | Ejecutar otra vez la 002 |

Una migración nueva:

- Usa el número siguiente, se puede repetir y deja su versión en una propiedad extendida.
- Explica al inicio qué cambia, qué requiere y cómo se revierte.
- Funciona en SQL Server 2016.
- Se agrega a la lista de `scripts/create-test-copy.sh`, a esta tabla y a [Modelo de datos](../docs/03-modelo-datos.md).

## Reconstruir sin respaldo

Crea una base vacía con datos ficticios, solo en el laboratorio:

```bash
./scripts/database-rebuild.sh alto_tabancura_disposable_original baseline   # original
./scripts/database-rebuild.sh alto_tabancura_disposable_valk11 valk11       # original + 001
```

La 002 y la 003 se aplican después, con `sqlcmd`. El nombre debe comenzar con `alto_tabancura_disposable_` y no se reemplaza una base existente. Para eliminarla:

```bash
./scripts/database-drop-disposable.sh alto_tabancura_disposable_original \
  --confirm-drop=alto_tabancura_disposable_original
```

## Comparar

```bash
./scripts/database-compare-schema.sh <base_1> <base_2>
```

Compara objetos, columnas, claves, índices, parámetros y código. `database-inventory.sh` y `database-extract-baseline.sh` obtienen los inventarios de `baseline/manifest/`. Todos exigen bases desechables locales.

Ningún script de esta sección se ejecuta contra producción.
