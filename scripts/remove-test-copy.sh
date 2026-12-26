#!/usr/bin/env bash
# Elimina solo una copia identificada por manifiesto y marca SQL coincidentes.
set -Eeuo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
run_id="${1:-}"
[[ "$run_id" =~ ^[a-f0-9]{32}$ && "${2:-}" == "--confirm=$run_id" ]] || { echo 'Uso: remove-test-copy.sh <run_id> --confirm=<run_id>' >&2; exit 2; }
manifest="data/inspection/test-run-${run_id}.txt"
[[ -f "$manifest" && ! -L "$manifest" ]] || { echo 'ERROR: falta manifiesto local.' >&2; exit 1; }
target="alto_tabancura_disposable_${run_id}"; web="valk-test-web-${run_id}"
grep -Fxq "run_id=$run_id" "$manifest" && grep -Fxq "database=$target" "$manifest" && grep -Fxq "web=$web" "$manifest" || { echo 'ERROR: manifiesto inconsistente.' >&2; exit 1; }
set -a; source .env; set +a
[[ "$APP_ENV" == local && "$APP_DB_HOST" == sqlserver ]] || { echo 'ERROR: se requiere Docker local.' >&2; exit 1; }
sql=(docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b)
marker="$("${sql[@]}" -d "$target" -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(32),value) FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Valk.TestRun';" | tr -d '[:space:]')"
[[ "$marker" == "$run_id" ]] || { echo 'ERROR: la marca SQL no coincide; no se eliminará nada.' >&2; exit 1; }
if docker inspect "$web" >/dev/null 2>&1; then
  label="$(docker inspect --format '{{index .Config.Labels "com.avx.valk.test-run"}}' "$web")"
  [[ "$label" == "$run_id" ]] || { echo 'ERROR: la marca del contenedor no coincide.' >&2; exit 1; }
  actual="$(docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$web" | sed -n 's/^APP_DB_NAME=//p')"
  [[ "$actual" == "$target" ]] || { echo 'ERROR: el contenedor no corresponde a la base.' >&2; exit 1; }
  docker rm -f "$web" >/dev/null
fi
"${sql[@]}" -Q "IF NOT EXISTS (SELECT 1 FROM [$target].sys.extended_properties WHERE class=0 AND name=N'AVX.Valk.TestRun' AND CONVERT(varchar(32),value)=N'$run_id') THROW 51000,'Marca no coincide.',1; ALTER DATABASE [$target] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$target];" >/dev/null
printf 'state=removed\n' >> "$manifest"
echo 'Copia identificada eliminada; manifiesto conservado.'
