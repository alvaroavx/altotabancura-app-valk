#!/usr/bin/env bash
# Uso: source después de cargar .env y resolver APP_DB_NAME / APP_BASE_URL.
# Fallar cerrado: ni un nombre ni APP_ENV por sí solos demuestran aislamiento.
valk_require_disposable() {
  local run_id="${VALK_TEST_RUN_ID:-}" test_db="${APP_DB_NAME:-}"
  local web="${VALK_TEST_WEB_CONTAINER:-}" env_mode env_db env_host mapping marker
  [[ "$run_id" =~ ^[a-f0-9]{32}$ ]] || { echo 'ERROR: falta identificador válido de ejecución desechable.' >&2; return 1; }
  [[ "$test_db" == "alto_tabancura_disposable_${run_id}" ]] || { echo 'ERROR: la base no corresponde a la ejecución desechable.' >&2; return 1; }
  [[ "${APP_ENV:-}" == local && "${APP_DB_HOST:-}" == sqlserver ]] || { echo 'ERROR: se requiere el laboratorio Docker local.' >&2; return 1; }
  [[ "${APP_BASE_URL:-}" =~ ^http://127\.0\.0\.1:([0-9]+)/?$ ]] || { echo 'ERROR: la URL debe usar localhost y un puerto explícito.' >&2; return 1; }
  local port="${BASH_REMATCH[1]}"
  [[ "$web" == "valk-test-web-${run_id}" ]] || { echo 'ERROR: falta contenedor web desechable de esta ejecución.' >&2; return 1; }
  [[ "$(docker inspect --format '{{index .Config.Labels "com.avx.valk.test-run"}}' "$web")" == "$run_id" ]] || { echo 'ERROR: marca del contenedor no coincide.' >&2; return 1; }
  env_mode="$(docker exec "$web" printenv APP_ENV)" || return 1
  env_db="$(docker exec "$web" printenv APP_DB_NAME)" || return 1
  env_host="$(docker exec "$web" printenv APP_DB_HOST)" || return 1
  mapping="$(docker port "$web" 80/tcp)" || return 1
  [[ "$env_mode" == local && "$env_db" == "$test_db" && "$env_host" == sqlserver && "$mapping" == "127.0.0.1:${port}" ]] || { echo 'ERROR: web y base desechable no coinciden.' >&2; return 1; }
  marker="$(docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b -d "$test_db" -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(32),value) FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Valk.TestRun';" | tr -d '[:space:]')" || return 1
  [[ "$marker" == "$run_id" ]] || { echo 'ERROR: la marca de propiedad de la base no coincide.' >&2; return 1; }
}
