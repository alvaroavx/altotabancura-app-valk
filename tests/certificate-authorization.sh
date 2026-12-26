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

base_url="${APP_BASE_URL%/}"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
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
  local jar="$1"
  local home="${jar}.home" token
  curl -sS -c "$jar" -b "$jar" -o "$home" "$base_url/"
  token="$(sed -n 's/.*<meta name="valk-csrf-token" content="\([^"]*\)".*/\1/p' "$home" | head -1)"
  [[ -n "$token" ]] || fail "no se obtuvo CSRF"
  printf '%s' "$token" > "${jar}.csrf"
}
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
login(){
  local jar="$1" user="$2" passw="$3"
  local body="${jar}.login" status
  status="$(post "$jar" "$body" Autentificar usuario "$user" pass "$passw" redsocial 1)"
  assert_status "$status" 200 "login $user"; grep -Fq '$.LoadMidBlock(2)' "$body" || fail "login $user sin sesión"
}
state(){ scalar "SELECT CONCAT((SELECT COUNT(*) FROM dbo.Certificado),'|',(SELECT COUNT(*) FROM dbo.ValkCertificateDocument WHERE Status='Ready'));"; }
reject_no_effect(){
  local expected="$1" jar="$2" action="$3"; shift 3
  local before after status body="$tmp_dir/reject-$RANDOM"
  before="$(state)"; status="$(post "$jar" "$body" "$action" "$@")"; after="$(state)"
  assert_status "$status" "$expected" "$action rechazada"; [[ "$before" == "$after" ]] || fail "$action produjo emisiones parciales"
  ! grep -Eqi 'SQLSTATE|/var/www|Warning:|Alumno Prueba' "$body" || fail "$action filtró detalles"
  status="$(post "$jar" "$tmp_dir/alive-$RANDOM" HeartBeat)"; assert_status "$status" 200 "sesión sigue operativa"
}

[[ "${APP_ENV:-}" == local ]] || fail "suite sólo local"
grep -Fq 'usuarios.length > 1' src/gate/js/jxCertificado.js || fail "cliente no conserva generación múltiple atómica"
grep -Fq 'usuarios.length > 1' src/cache/jx1.0.js || fail "bundle no conserva generación múltiple atómica"
if [[ "${SKIP_PREPARE_TEST_ACCOUNTS:-0}" != 1 ]]; then ./scripts/prepare-test-accounts.sh >/dev/null; fi
admin_username="${TEST_ADMIN_USERNAME:-admin.prueba@local.test}"
a1="$(scalar "SELECT IdUsuario FROM dbo.Usuario WHERE Username='99999991';")"
a2="$(scalar "SELECT IdUsuario FROM dbo.Usuario WHERE Username='99999992';")"
b1="$(scalar "SELECT IdUsuario FROM dbo.Usuario WHERE Username='99999995';")"
b2="$(scalar "SELECT IdUsuario FROM dbo.Usuario WHERE Username='99999996';")"
ub="$(scalar "SELECT s.IdUniversidad FROM dbo.Usuario u JOIN dbo.Sede s ON s.IdSede=u.IdSede WHERE u.IdUsuario=$b1;")"
student="$tmp_dir/student.cookies"; student2="$tmp_dir/student2.cookies"; teacher="$tmp_dir/teacher.cookies"; admin="$tmp_dir/admin.cookies"
login "$student" 99999991 "${TEST_STUDENT_PASSWORD:-9999}"
login "$student2" 99999992 "${TEST_STUDENT_PASSWORD:-9999}"
login "$teacher" docente.prueba@local.test "${TEST_TEACHER_PASSWORD:-DocenteLocal2026!}"
login "$admin" "$admin_username" "${TEST_ADMIN_PASSWORD:-AltoLocal2026!}"

status="$(post "$student" "$tmp_dir/ac01" VistaAlumno idusuario "$b1")"; assert_status "$status" 200 AC-01; grep -Fq 'Prueba Uno' "$tmp_dir/ac01" || fail AC-01; ! grep -Fq 'Prueba B Uno' "$tmp_dir/ac01" || fail AC-01; pass 'AC-01 alumno consulta sólo su ficha y vacunas'
reject_no_effect 403 "$student" GenerarCertificado idusuario "$a2" multiple 0; pass 'AC-02 alumno no accede a otro alumno'
status="$(post "$student" "$tmp_dir/ac03" GenerarCertificado idusuario "$a1" multiple 0)"; assert_status "$status" 200 AC-03; own_url="$(cat "$tmp_dir/ac03")"; [[ "$own_url" =~ /o/[a-f0-9]{32}\.pdf$ ]] || fail AC-03; status="$(curl -sS -b "$student" -o "$tmp_dir/ac03.pdf" -w '%{http_code}' "$own_url")"; assert_status "$status" 200 AC-03; pass 'AC-03 alumno genera y descarga su certificado'
reject_no_effect 403 "$student" GenerarCertificado idusuario "$a2" multiple 0; pass 'AC-04 alumno no genera certificado ajeno'
reject_no_effect 403 "$student" GenerarCertificado usuarios "$a1,$a2" multiple 1; pass 'AC-05 alumno no solicita generación múltiple'

status="$(post "$teacher" "$tmp_dir/ac06" LoadResultadosPaginado busqueda 'Alumno Prueba' iduniversidad '' idsede '' idcarrera '' fechavacunadesde '' fechavacunahasta '' numeropagina 1 tamanopagina 20 orderby 1)"; assert_status "$status" 200 AC-06; grep -Fq 'Prueba Uno' "$tmp_dir/ac06" || fail 'AC-06 no lista a los alumnos de su universidad'; ! grep -Fq 'Prueba B Uno' "$tmp_dir/ac06" || fail AC-06; pass 'AC-06 docente lista sólo su universidad'
status="$(post "$teacher" "$tmp_dir/ac07" LoadResultadosPaginado busqueda 'Prueba B Uno' iduniversidad "$ub" idsede '' idcarrera '' fechavacunadesde '' fechavacunahasta '' numeropagina 1 tamanopagina 20 orderby 1)"; assert_status "$status" 200 AC-07; grep -Fq 'id="resultstable"' "$tmp_dir/ac07" || fail 'AC-07 no devolvió la tabla de resultados'; ! grep -Fq 'Prueba B Uno' "$tmp_dir/ac07" || fail AC-07; pass 'AC-07 filtro manipulado no cambia universidad docente'
status="$(post "$teacher" "$tmp_dir/ac08" GenerarCertificado idusuario "$a1" multiple 0)"; assert_status "$status" 200 AC-08; pass 'AC-08 docente genera certificado de su universidad'
reject_no_effect 403 "$teacher" GenerarCertificado idusuario "$b1" multiple 0; pass 'AC-09 docente no genera para otra universidad'
status="$(post "$teacher" "$tmp_dir/ac10" GenerarCertificado usuarios "$a1,$a2" multiple 1)"; assert_status "$status" 200 AC-10; teacher_url="$(cat "$tmp_dir/ac10")"; pass 'AC-10 docente genera conjunto autorizado'
reject_no_effect 403 "$teacher" GenerarCertificado usuarios "$a1,$b1" multiple 1; pass 'AC-11 conjunto mixto se rechaza atómicamente'
status="$(post "$teacher" "$tmp_dir/ac12" GenerarCertificadoTabla usuarios "$a1,$a2")"; assert_status "$status" 200 AC-12; pass 'AC-12 docente genera tabla autorizada'
six_ids="$(scalar "SELECT STRING_AGG(CONVERT(varchar(20),EntityId),',') WITHIN GROUP (ORDER BY FixtureKey) FROM dbo.ValkTestFixture WHERE Kind='user' AND FixtureKey IN ('99999991','99999992','99999993','99999997','99999998','99999999');")"
[[ "$six_ids" =~ ^[0-9]+(,[0-9]+){5}$ ]] || fail 'no se identificaron seis fixtures de la universidad docente'
status="$(post "$teacher" "$tmp_dir/six-url" GenerarCertificadoTabla usuarios "$six_ids")"; assert_status "$status" 200 'tabla de seis alumnos'
six_url="$(cat "$tmp_dir/six-url")"
[[ "$six_url" =~ ^http://127\.0\.0\.1:[0-9]+/o/[a-f0-9]{32}\.pdf$ ]] || fail 'URL inesperada para tabla de seis alumnos'
status="$(curl -sS -b "$teacher" -o "$tmp_dir/six.pdf" -w '%{http_code}' "$six_url")"; assert_status "$status" 200 'descarga de tabla de seis alumnos'
[[ "$(head -c 5 "$tmp_dir/six.pdf")" == '%PDF-' ]] || fail 'tabla de seis alumnos no es PDF'
pdftotext -layout "$tmp_dir/six.pdf" "$tmp_dir/six.txt"
for name in Uno Dos Tres Cuatro Cinco Seis; do grep -Fq "$name" "$tmp_dir/six.txt" || fail 'tabla no contiene los seis alumnos'; done
pass 'docente genera y descarga tabla real con seis alumnos autorizados'
reject_no_effect 403 "$teacher" GenerarCertificadoTabla usuarios "$a1,$b1"; pass 'AC-13 tabla mixta se rechaza atómicamente'
reject_no_effect 404 "$teacher" GenerarCertificado idusuario 2147483647 multiple 0; pass 'AC-14 identificador inexistente se rechaza'
reject_no_effect 400 "$teacher" GenerarCertificado usuarios "$a1,$a1" multiple 1; reject_no_effect 400 "$teacher" GenerarCertificado usuarios 'abc' multiple 1; pass 'AC-15 lista duplicada o no entera se rechaza'
status="$(curl -sS -o "$tmp_dir/ac16" -w '%{http_code}' "$own_url")"; assert_status "$status" 401 AC-16; [[ "$(head -c 5 "$tmp_dir/ac16")" != '%PDF-' ]] || fail AC-16; pass 'AC-16 descarga nueva anónima se rechaza'
status="$(curl -sS -b "$student2" -o "$tmp_dir/ac17" -w '%{http_code}' "$own_url")"; assert_status "$status" 404 AC-17; pass 'AC-17 alumno no descarga certificado ajeno'
status="$(curl -sS -b "$teacher" -o "$tmp_dir/ac18" -w '%{http_code}' "$teacher_url")"; assert_status "$status" 200 AC-18; [[ "$(head -c 5 "$tmp_dir/ac18")" == '%PDF-' ]] || fail AC-18; pass 'AC-18 docente descarga consolidado autorizado'

mixed_id="$(openssl rand -hex 16)"
admin_sql -v TestAdminUsername="$admin_username" -Q "SET NOCOUNT ON; IF EXISTS(SELECT 1 FROM dbo.ValkCertificateDocument WHERE PublicId='$mixed_id') THROW 51000,'Colisión de documento de prueba.',1; INSERT dbo.ValkCertificateDocument(PublicId,PhysicalName,DownloadName,DocumentType,IdActor,Status,CompletedAt) VALUES('$mixed_id','$mixed_id.pdf','mixed.pdf','multiple',(SELECT IdUsuario FROM dbo.Usuario WHERE Username='\$(TestAdminUsername)'),'Ready',SYSUTCDATETIME()); DECLARE @d bigint=SCOPE_IDENTITY(); INSERT dbo.ValkCertificateDocumentUser VALUES(@d,$a1),(@d,$b1);" >/dev/null
status="$(curl -sS -b "$teacher" -o "$tmp_dir/ac19" -w '%{http_code}' "$base_url/o/$mixed_id.pdf")"; assert_status "$status" 404 AC-19; pass 'AC-19 docente no descarga consolidado mixto'
status="$(post "$admin" "$tmp_dir/ac20" GenerarCertificado idusuario "$b1" multiple 0)"; assert_status "$status" 200 AC-20; admin_url="$(cat "$tmp_dir/ac20")"; status="$(curl -sS -b "$admin" -o "$tmp_dir/ac20.pdf" -w '%{http_code}' "$admin_url")"; assert_status "$status" 200 AC-20; pass 'AC-20 administrador opera globalmente'

failed_before="$(scalar "SELECT COUNT(*) FROM dbo.ValkCertificateDocument WHERE Status='Failed';")"; status="$(post "$teacher" "$tmp_dir/ac21" GenerarCertificado idusuario "$a1" multiple 0 simulatefailure 1)"; assert_status "$status" 500 AC-21; failed_after="$(scalar "SELECT COUNT(*) FROM dbo.ValkCertificateDocument WHERE Status='Failed';")"; [[ "$failed_after" == "$((failed_before+1))" ]] || fail AC-21; pass 'AC-21 fallo PDF deja Failed y no Ready'
reject_no_effect 400 "$admin" GenerarCertificado idusuario "$b2" multiple 0; pass 'AC-22 alumno sin vacunas no produce emisión parcial'
historical="$base_url/o/certificado${a1}.pdf"; status="$(curl -sS -o "$tmp_dir/ac23a" -w '%{http_code}' "$historical")"; assert_status "$status" 401 AC-23; status="$(curl -sS -b "$admin" -o "$tmp_dir/ac23b" -w '%{http_code}' "$historical")"; assert_status "$status" 404 AC-23; pass 'AC-23 URL histórica predecible no concede acceso'

printf '\nResultado autorización: %d casos aprobados.\n' "$passed"
