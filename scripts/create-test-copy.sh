#!/usr/bin/env bash
# Restaura una copia identificada; nunca reemplaza la base de referencia.
set -Eeuo pipefail
trap 'echo "ERROR: preparación interrumpida en la línea $LINENO; revisar el manifiesto local." >&2' ERR
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
set -a; source .env; set +a
[[ "${APP_ENV:-}" == local && "${APP_DB_HOST:-}" == sqlserver ]] || { echo 'ERROR: se requiere Docker local.' >&2; exit 1; }
[[ "$APP_DB_USER" =~ ^[A-Za-z][A-Za-z0-9_]{2,63}$ ]] || exit 1
backup="${VALK_TEST_BACKUP:-$BACKUP_FILE}"
[[ "$backup" =~ ^[A-Za-z0-9._-]+\.bak$ ]] || { echo 'ERROR: nombre de respaldo inválido.' >&2; exit 1; }
[[ -f "data/$backup" && ! -L "data/$backup" ]] || { echo 'ERROR: falta respaldo local de referencia anterior a rendimiento.' >&2; exit 1; }
run_id="${VALK_TEST_RUN_ID:-$(openssl rand -hex 16)}"
[[ "$run_id" =~ ^[a-f0-9]{32}$ ]] || { echo 'ERROR: identificador de ejecución inválido.' >&2; exit 1; }
target="alto_tabancura_disposable_${run_id}"
web="valk-test-web-${run_id}"
port="${VALK_TEST_PORT:-18082}"
[[ "$port" =~ ^[0-9]+$ ]] && (( port >= 1024 && port <= 65535 )) || exit 1
python3 - "$port" <<'PY'
import socket, sys
with socket.socket() as sock:
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        sock.bind(('127.0.0.1', int(sys.argv[1])))
    except OSError:
        raise SystemExit('ERROR: puerto de prueba ocupado; no se crearon recursos.')
PY
umask 077
mkdir -p data/inspection
manifest="data/inspection/test-run-${run_id}.txt"
[[ ! -e "$manifest" ]] || { echo 'ERROR: colisión de manifiesto.' >&2; exit 1; }
printf 'run_id=%s\ndatabase=%s\nweb=%s\nport=%s\nbackup=%s\nstate=preparing\n' "$run_id" "$target" "$web" "$port" "$backup" > "$manifest"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
sql=(docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b)
existing="$("${sql[@]}" -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name=N'$target';" | tr -d '[:space:]')"
[[ "$existing" == 0 ]] || { echo 'ERROR: colisión de nombre; no se modificó la base existente.' >&2; exit 1; }
sql_container="$(docker compose ps -q sqlserver)"
[[ -n "$sql_container" ]] || { echo 'ERROR: SQL Server local no está activo.' >&2; exit 1; }
# La copia conserva 0600 y se entrega al usuario interno de SQL Server; el respaldo
# original permanece intacto. El nombre y el manifiesto permiten recuperarla.
path="/var/opt/mssql/data/${target}_source.bak"
digest="$(sha256sum "data/$backup" | cut -d ' ' -f1)"
[[ "$digest" =~ ^[a-f0-9]{64}$ ]] || exit 1
docker exec "$sql_container" test ! -e "$path" || { echo 'ERROR: colisión de copia temporal del respaldo.' >&2; exit 1; }
printf 'temporary_backup=%s\nbackup_sha256=%s\n' "$path" "$digest" >> "$manifest"
docker cp "data/$backup" "$sql_container:$path"
docker exec -u 0 "$sql_container" chown 10001:0 "$path"
docker exec -u 0 "$sql_container" chmod 600 "$path"
printf "RESTORE VERIFYONLY FROM DISK=N'%s';\nGO\n" "$path" | "${sql[@]}" >/dev/null
printf "RESTORE FILELISTONLY FROM DISK=N'%s';\nGO\n" "$path" | "${sql[@]}" -h -1 -W -s '|' > "$tmp_dir/files"
moves=''; data_index=0; log_index=0
while IFS='|' read -r logical _ type _; do
  logical="${logical#"${logical%%[![:space:]]*}"}"; logical="${logical%"${logical##*[![:space:]]}"}"
  type="${type//[[:space:]]/}"
  [[ "$type" == D || "$type" == L ]] || continue
  [[ "$logical" =~ ^[A-Za-z0-9_.\ -]+$ ]] || { echo 'ERROR: nombre lógico no admitido; no se restaurará.' >&2; exit 1; }
  logical="${logical//\'/\'\'}"
  if [[ "$type" == D ]]; then
    data_index=$((data_index+1)); extension=ndf; [[ $data_index -ne 1 ]] || extension=mdf
    file="/var/opt/mssql/data/${target}_data_${data_index}.${extension}"
  else
    log_index=$((log_index+1)); file="/var/opt/mssql/data/${target}_log_${log_index}.ldf"
  fi
  moves+="MOVE N'$logical' TO N'$file',"
done < "$tmp_dir/files"
(( data_index > 0 && log_index > 0 )) || { echo 'ERROR: no se identificaron archivos del respaldo.' >&2; exit 1; }
printf "RESTORE DATABASE [%s] FROM DISK=N'%s' WITH %s RECOVERY;\nGO\n" "$target" "$path" "$moves" | "${sql[@]}" >/dev/null
docker exec "$sql_container" rm -f "$path"
printf "USE [%s]; EXEC sys.sp_addextendedproperty @name=N'AVX.Valk.TestRun', @value=N'%s';\nIF EXISTS(SELECT 1 FROM sys.database_principals WHERE name=N'%s') ALTER USER [%s] WITH LOGIN=[%s]; ELSE CREATE USER [%s] FOR LOGIN [%s];\nGRANT CONNECT TO [%s]; GRANT EXECUTE TO [%s];\nGO\n" "$target" "$run_id" "$APP_DB_USER" "$APP_DB_USER" "$APP_DB_USER" "$APP_DB_USER" "$APP_DB_USER" "$APP_DB_USER" "$APP_DB_USER" | "${sql[@]}" >/dev/null
for migration in database/migrations/001_valk11_certificate_authorization.sql database/migrations/002_rendimiento_consultas.sql database/migrations/003_correccion_busqueda.sql; do
  "${sql[@]}" -d "$target" -i /dev/stdin < "$migration" >/dev/null
done
compose=(docker compose)
if [[ "${VALK_COVERAGE:-0}" == 1 ]]; then
  [[ -n "${VALK_COVERAGE_DIR:-}" && -d "$VALK_COVERAGE_DIR/php" ]] || { echo 'ERROR: falta directorio privado de cobertura.' >&2; exit 1; }
  compose+=( -f compose.yaml -f tests/coverage/compose.yaml )
fi
"${compose[@]}" run -d --no-deps --name "$web" --label "com.avx.valk.test-run=$run_id" -p "127.0.0.1:${port}:80" -e "APP_DB_NAME=$target" -e "APP_BASE_URL=http://127.0.0.1:${port}/" web >/dev/null
printf 'state=ready\n' >> "$manifest"
printf 'Copia lista. Manifiesto: %s\n' "$manifest"
printf 'export VALK_TEST_RUN_ID=%s APP_DB_NAME=%s VALK_TEST_WEB_CONTAINER=%s APP_BASE_URL=http://127.0.0.1:%s/\n' "$run_id" "$target" "$web" "$port"
