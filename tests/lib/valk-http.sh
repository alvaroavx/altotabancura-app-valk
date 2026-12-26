# Helpers compartidos por las suites HTTP del laboratorio. Uso: source tests/lib/valk-http.sh
# Requiere: cwd en la raíz del proyecto, .env del laboratorio y contenedores levantados.

database_override="${APP_DB_NAME:-}"
base_url_override="${APP_BASE_URL:-}"
set -a; source .env; set +a
[[ -z "$database_override" ]] || APP_DB_NAME="$database_override"
[[ -z "$base_url_override" ]] || APP_BASE_URL="$base_url_override"

source tests/lib/require-disposable.sh
valk_require_disposable

base_url="${APP_BASE_URL%/}"
admin_username="${TEST_ADMIN_USERNAME:-admin.prueba@local.test}"
admin_password="${TEST_ADMIN_PASSWORD:-AltoLocal2026!}"
student_password="${TEST_STUDENT_PASSWORD:-9999}"
tmp_dir="$(mktemp -d)"
passed=0

fail(){ echo "not ok - $1" >&2; exit 1; }
pass(){ passed=$((passed+1)); printf 'ok %02d - %s\n' "$passed" "$1"; }
assert_status(){ [[ "$1" == "$2" ]] || fail "$3 (esperado $2, recibido $1)"; }

admin_sql(){ docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b -d "$APP_DB_NAME" "$@"; }
scalar(){ admin_sql -h -1 -W -Q "SET NOCOUNT ON; $1" | tr -d '\r' | sed '/^[[:space:]]*$/d' | tail -1 | xargs; }

payload(){
  local action="$1"; shift; local raw="<njong>valk<alvax>${action}"
  while (( $# >= 2 )); do raw+="<njong>$1<alvax>$2"; shift 2; done
  raw+="<njong>edward<alvax>0<njong>load<alvax>dashboard<njong>idload<alvax>1<njong>media<alvax>1280"
  RAW_PAYLOAD="$raw" php -r 'echo base64_encode(rawurlencode(getenv("RAW_PAYLOAD")));'
}
init_session(){
  local jar="$1" home="${1}.home" token
  curl -sS -c "$jar" -b "$jar" -o "$home" "$base_url/"
  token="$(sed -n 's/.*<meta name="valk-csrf-token" content="\([^"]*\)".*/\1/p' "$home" | head -1)"
  [[ -n "$token" ]] || fail "no se obtuvo CSRF"
  printf '%s' "$token" > "${jar}.csrf"
}
# post <jar> <archivo-respuesta> <acción> [clave valor]... → imprime el código HTTP
post(){
  local jar="$1" body="$2" action="$3"; shift 3
  [[ -s "${jar}.csrf" ]] || init_session "$jar"
  local raw status headers="${body}.headers" token
  raw="$(payload "$action" "$@")"; token="$(cat "${jar}.csrf")"
  status="$(curl -sS -c "$jar" -b "$jar" -H "X-Valk-CSRF-Token: $token" -D "$headers" -o "$body" -w '%{http_code}' --data-urlencode "rawdata=$raw" "$base_url/g")"
  token="$(awk 'BEGIN{IGNORECASE=1}/^X-Valk-CSRF-Token:/{gsub("\r","",$2);print $2}' "$headers" | tail -1)"
  [[ -z "$token" ]] || printf '%s' "$token" > "${jar}.csrf"
  printf '%s' "$status"
}
# get <jar|-> <archivo-respuesta> <ruta> → imprime el código HTTP
get(){
  local jar="$1" body="$2" path="$3"
  if [[ "$jar" == "-" ]]; then curl -sS -o "$body" -w '%{http_code}' "$base_url$path"
  else curl -sS -c "$jar" -b "$jar" -o "$body" -w '%{http_code}' "$base_url$path"; fi
}
login(){
  local jar="$1" user="$2" passw="$3" body="${1}.login" status
  status="$(post "$jar" "$body" Autentificar usuario "$user" pass "$passw" redsocial 1)"
  assert_status "$status" 200 "login $user"; grep -Fq '$.LoadMidBlock(2)' "$body" || fail "login $user sin sesión"
}
prepare_accounts(){
  if [[ "${SKIP_PREPARE_TEST_ACCOUNTS:-0}" != 1 ]]; then ./scripts/prepare-test-accounts.sh >/dev/null; fi
}
