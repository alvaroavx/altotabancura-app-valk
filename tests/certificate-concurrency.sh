#!/usr/bin/env bash
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
database_override="${APP_DB_NAME:-}"
base_url_override="${APP_BASE_URL:-}"
set -a; source .env; set +a
[[ -z "$database_override" ]] || APP_DB_NAME="$database_override"
[[ -z "$base_url_override" ]] || APP_BASE_URL="$base_url_override"
source tests/lib/require-disposable.sh
valk_require_disposable
base_url="${APP_BASE_URL%/}"; tmp_dir="$(mktemp -d)"; workers=4
trap 'rm -rf "$tmp_dir"' EXIT

fail(){ echo "not ok - $1" >&2; exit 1; }
sql(){ docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b -d "$APP_DB_NAME" -h -1 -W -Q "SET NOCOUNT ON; $1" | tr -d '\r' | sed '/^[[:space:]]*$/d' | tail -1 | xargs; }
payload(){
 local action="$1"; shift; local raw="<njong>valk<alvax>$action"
 while (( $# >= 2 )); do raw+="<njong>$1<alvax>$2"; shift 2; done
 raw+="<njong>edward<alvax>0<njong>load<alvax>dashboard<njong>idload<alvax>1<njong>media<alvax>1280"
 RAW_PAYLOAD="$raw" php -r 'echo base64_encode(rawurlencode(getenv("RAW_PAYLOAD")));'
}
post(){
 local jar="$1" token="$2" body="$3"; shift 3; local raw
 raw="$(payload "$@")"
 curl -sS -b "$jar" -c "$jar" -H "X-Valk-CSRF-Token: $token" -o "$body" -w '%{http_code}' --data-urlencode "rawdata=$raw" "$base_url/g"
}

if [[ "${SKIP_PREPARE_TEST_ACCOUNTS:-0}" != 1 ]]; then ./scripts/prepare-test-accounts.sh >/dev/null; fi
student_id="$(sql "SELECT IdUsuario FROM dbo.Usuario WHERE Username='99999991';")"
before_docs="$(sql "SELECT COUNT(*) FROM dbo.ValkCertificateDocument WHERE IdActor=$student_id AND Status='Ready';")"
before_issues="$(sql "SELECT COUNT(*) FROM dbo.Certificado WHERE IdUsuario=$student_id;")"

for i in $(seq 1 "$workers"); do
 jar="$tmp_dir/$i.cookies"; home="$tmp_dir/$i.home"; login="$tmp_dir/$i.login"
 curl -sS -c "$jar" -b "$jar" -o "$home" "$base_url/"
 token="$(sed -n 's/.*<meta name="valk-csrf-token" content="\([^"]*\)".*/\1/p' "$home" | head -1)"
 status="$(post "$jar" "$token" "$login" Autentificar usuario 99999991 pass "${TEST_STUDENT_PASSWORD:-9999}" redsocial 1)"
 [[ "$status" == 200 ]] || fail "login concurrente $i"
 token="$(sed -n 's/.*X-Valk-CSRF-Token: *\([^[:space:]]*\).*/\1/p' "${login}.headers" 2>/dev/null || true)"
 # El token rota en login; se obtiene de una petición autenticada a la portada.
 curl -sS -c "$jar" -b "$jar" -o "$home" "$base_url/"
 token="$(sed -n 's/.*<meta name="valk-csrf-token" content="\([^"]*\)".*/\1/p' "$home" | head -1)"
 printf '%s' "$token" > "$tmp_dir/$i.token"
done

start_ms="$(php -r 'printf("%.0f", microtime(true) * 1000);')"
for i in $(seq 1 "$workers"); do
 (
   status="$(post "$tmp_dir/$i.cookies" "$(cat "$tmp_dir/$i.token")" "$tmp_dir/$i.url" GenerarCertificado idusuario "$student_id" multiple 0)"
   [[ "$status" == 200 ]] || exit 1
 ) &
done
wait || fail "alguna generación concurrente falló"
elapsed_ms=$(( $(php -r 'printf("%.0f", microtime(true) * 1000);') - start_ms ))

sort -u "$tmp_dir"/*.url > "$tmp_dir/urls"
[[ "$(wc -l < "$tmp_dir/urls" | xargs)" == "$workers" ]] || fail "los identificadores opacos colisionaron"
for i in $(seq 1 "$workers"); do
 url="$(cat "$tmp_dir/$i.url")"
 [[ "$url" =~ /o/[a-f0-9]{32}\.pdf$ ]] || fail "URL concurrente inválida"
 status="$(curl -sS -b "$tmp_dir/$i.cookies" -o "$tmp_dir/$i.pdf" -w '%{http_code}' "$url")"
 [[ "$status" == 200 && "$(head -c 5 "$tmp_dir/$i.pdf")" == '%PDF-' ]] || fail "PDF concurrente no descargable"
done

after_docs="$(sql "SELECT COUNT(*) FROM dbo.ValkCertificateDocument WHERE IdActor=$student_id AND Status='Ready';")"
after_issues="$(sql "SELECT COUNT(*) FROM dbo.Certificado WHERE IdUsuario=$student_id;")"
[[ "$after_docs" == "$((before_docs+workers))" ]] || fail "cantidad Ready concurrente incorrecta"
[[ "$after_issues" == "$((before_issues+workers))" ]] || fail "cantidad de emisiones concurrente incorrecta"
printf 'ok - %d generaciones concurrentes, IDs únicos y PDFs válidos en %d ms\n' "$workers" "$elapsed_ms"
