# 09 · Entorno local

Laboratorio Docker con PHP 8.5.12 sobre Apache y SQL Server 2019. No se conecta a producción, no publica el puerto de SQL Server y solo responde en `127.0.0.1`.

## Requisitos

- Docker Engine con Compose v2 y al menos 2 GB libres para SQL Server.
- Un respaldo `.bak` en `data/`. La carpeta no viene en el repositorio: crearla con `mkdir -p data` antes de levantar Docker y pedir el respaldo al responsable del proyecto.
- Para las pruebas de navegador, Node.js y Google Chrome. Para las utilidades, PHP y Python 3.

## Primera vez

```bash
./scripts/setup-env.sh                 # crea .env con contraseñas aleatorias; exige un solo .bak en data/
docker compose build web
docker compose up -d sqlserver         # esperar a que figure healthy
./scripts/inspect-backup.sh
./scripts/restore-db.sh                # se detiene si la base ya existe
./scripts/verify-db.sh
```

`restore-db.sh` deja la base como está en el respaldo. Si es anterior a las migraciones, hay que aplicarlas en orden:

```bash
set -a; source .env; set +a
for m in 001_valk11_certificate_authorization 002_rendimiento_consultas 003_correccion_busqueda; do
  docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver \
    /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b -d "$APP_DB_NAME" -i /dev/stdin < "database/migrations/$m.sql"
done
```

Luego se levanta la aplicación:

```bash
docker compose up -d web
./scripts/smoke-test.sh                # extensiones y portada
```

La dirección es `APP_BASE_URL` de `.env`. Si el puerto está ocupado, cambiar `APP_HTTP_PORT` y `APP_BASE_URL` y recrear `web`.

## Uso diario

```bash
docker compose up -d
docker compose logs --tail=200 web
docker compose stop
```

`docker compose down -v` borra la base local: usarlo solo para reconstruirla.

Los cambios en `src/` se ven al recargar, salvo los que dependen de la [caché](01-arquitectura.md#caché-de-javascript-y-css). Apache no puede escribir en `src/cache`: los paquetes se generan con `php scripts/build-bundles.php`.

La instancia habitual sirve para mirar. Las cuentas ficticias y las pruebas que escriben usan una [copia desechable](../tests/README.md).

## Scripts

| Script | Uso |
|---|---|
| `setup-env.sh`, `inspect-backup.sh`, `restore-db.sh`, `verify-db.sh`, `smoke-test.sh` | Preparar y comprobar el laboratorio |
| `create-test-copy.sh`, `prepare-test-accounts.sh`, `remove-test-copy.sh`, `recover-test-copy.sh` | Copias desechables |
| `build-bundles.php` | Paquetes de JavaScript |
| `database-*.sh` | Reconstruir, comparar e inventariar la base |

## Diferencias con producción

| Tema | Laboratorio | Producción |
|---|---|---|
| Rutas | Distinguen mayúsculas | No las distinguen |
| Servidor web | Apache, `.htaccess` | IIS, `web.config` |
| SQL Server | 2019, compatibilidad 130 | 2016 |
| Errores | `docker compose logs web` | `log/php_errors.log` |

Un respaldo creado en SQL Server 2019 no se puede restaurar en producción.
