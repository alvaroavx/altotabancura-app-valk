#!/usr/bin/env bash
# Recupera recursos de una ejecución interrumpida solo con evidencia coincidente.
set -Eeuo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
id="${1:-}"
[[ "$id" =~ ^[a-f0-9]{32}$ && "${2:-}" == "--confirm=$id" ]] || { echo 'Uso: recover-test-copy.sh <id> --confirm=<id>' >&2; exit 2; }
manifest="data/inspection/test-run-${id}.txt"; db="alto_tabancura_disposable_${id}"; web="valk-test-web-${id}"
[[ -f "$manifest" && ! -L "$manifest" ]] && grep -Fxq "run_id=$id" "$manifest" && grep -Fxq "database=$db" "$manifest" && grep -Fxq "web=$web" "$manifest" || { echo 'ERROR: manifiesto ausente o inconsistente.' >&2; exit 1; }
set -a; source .env; set +a
[[ "${APP_ENV:-}" == local && "${APP_DB_HOST:-}" == sqlserver ]] || { echo 'ERROR: se requiere Docker local.' >&2; exit 1; }
container="$(docker compose ps -q sqlserver)"
[[ -n "$container" ]] || exit 1
exists="$(docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name=N'$db';" | tr -d '[:space:]')"
if [[ "$exists" == 1 ]]; then
  # remove-test-copy rechaza una base sin marca; nunca la borra por nombre.
  ./scripts/remove-test-copy.sh "$id" "--confirm=$id"
elif [[ "$exists" == 0 ]]; then
  if docker inspect "$web" >/dev/null 2>&1; then
    label="$(docker inspect --format '{{index .Config.Labels "com.avx.valk.test-run"}}' "$web")"
    [[ "$label" == "$id" ]] || { echo 'ERROR: la marca del contenedor no coincide.' >&2; exit 1; }
    actual="$(docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$web" | sed -n 's/^APP_DB_NAME=//p')"
    [[ "$actual" == "$db" ]] || { echo 'ERROR: contenedor con propiedad inconsistente.' >&2; exit 1; }
    docker rm -f "$web" >/dev/null
  fi
else
  echo 'ERROR: no se pudo determinar el estado de la base.' >&2; exit 1
fi
path="/var/opt/mssql/data/${db}_source.bak"
if docker exec "$container" test -e "$path"; then
  grep -Fxq "temporary_backup=$path" "$manifest" || { echo 'ERROR: respaldo temporal sin manifiesto.' >&2; exit 1; }
  expected="$(sed -n 's/^backup_sha256=//p' "$manifest")"
  [[ "$expected" =~ ^[a-f0-9]{64}$ ]] || { echo 'ERROR: falta huella del respaldo temporal.' >&2; exit 1; }
  actual="$(docker exec "$container" sha256sum "$path" | cut -d ' ' -f1)"
  [[ "$actual" == "$expected" ]] || { echo 'ERROR: huella de respaldo temporal no coincide.' >&2; exit 1; }
  docker exec "$container" rm -- "$path"
fi
printf 'state=recovered\n' >> "$manifest"
echo 'Recuperación verificada; manifiesto conservado.'
