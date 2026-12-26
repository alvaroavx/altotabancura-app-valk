#!/usr/bin/env bash
set -euo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source tests/lib/valk-http.sh

base_url="${APP_BASE_URL%/}"
student_username="${TEST_STUDENT_USERNAME:-99999991}"
student_password="${TEST_STUDENT_PASSWORD:-9999}"
student_id="${TEST_STUDENT_ID:-$(scalar "SELECT EntityId FROM dbo.ValkTestFixture WHERE Kind='user' AND FixtureKey='99999991';")}"
trap 'rm -rf "$tmp_dir"' EXIT

[[ "$base_url" =~ ^http://127\.0\.0\.1:[0-9]+$ ]] || { echo 'ERROR: smoke test sólo localhost.' >&2; exit 1; }
[[ "$student_id" =~ ^[0-9]+$ ]] || { echo 'ERROR: TEST_STUDENT_ID inválido.' >&2; exit 1; }

payload(){
    local action="$1"; shift
    local raw="<njong>valk<alvax>${action}"
    while (( $# >= 2 )); do raw+="<njong>$1<alvax>$2"; shift 2; done
    raw+="<njong>edward<alvax>0<njong>load<alvax>dashboard<njong>idload<alvax>1<njong>media<alvax>1280"
    RAW_PAYLOAD="$raw" php -r 'echo base64_encode(rawurlencode(getenv("RAW_PAYLOAD")));'
}

jar="$tmp_dir/cookies"
home="$tmp_dir/home"
curl -sS -c "$jar" -b "$jar" -o "$home" "$base_url/"
token="$(sed -n 's/.*<meta name="valk-csrf-token" content="\([^"]*\)".*/\1/p' "$home" | head -1)"
[[ -n "$token" ]] || { echo 'ERROR: no se obtuvo CSRF.' >&2; exit 1; }

post(){
    local body="$1" action="$2"; shift 2
    local headers="${body}.headers" status next_token
    status="$(curl -sS -c "$jar" -b "$jar" -H "X-Valk-CSRF-Token: $token" -D "$headers" -o "$body" -w '%{http_code}' --data-urlencode "rawdata=$(payload "$action" "$@")" "$base_url/g")"
    if [[ "$status" != 200 ]]; then
        echo "ERROR: $action respondió HTTP $status." >&2
        [[ "${STATE_A_SHOW_ERROR:-0}" != 1 ]] || sed -n '1,20p' "$body" >&2
        exit 1
    fi
    next_token="$(awk 'BEGIN{IGNORECASE=1}/^X-Valk-CSRF-Token:/{gsub("\r","",$2);print $2}' "$headers" | tail -1)"
    [[ -z "$next_token" ]] || token="$next_token"
}

post "$tmp_dir/login" Autentificar usuario "$student_username" pass "$student_password" redsocial 1
grep -Fq '$.LoadMidBlock(2)' "$tmp_dir/login" || { echo 'ERROR: el login original no inició sesión.' >&2; exit 1; }
post "$tmp_dir/view" VistaAlumno idusuario "$student_id"
grep -Fq 'Alumno Prueba Uno' "$tmp_dir/view" || { echo 'ERROR: la ficha ficticia no se recuperó.' >&2; exit 1; }
post "$tmp_dir/url" GenerarCertificado idusuario "$student_id" multiple 0
certificate_url="$(cat "$tmp_dir/url")"
[[ "$certificate_url" =~ ^http://127\.0\.0\.1:[0-9]+/o/.+\.pdf$ ]] || { echo 'ERROR: URL de certificado original inválida.' >&2; exit 1; }
status="$(curl -sS -b "$jar" -o "$tmp_dir/certificate.pdf" -w '%{http_code}' "$certificate_url")"
[[ "$status" == 200 && "$(head -c 5 "$tmp_dir/certificate.pdf")" == '%PDF-' ]] || { echo 'ERROR: certificado original no descargable.' >&2; exit 1; }

echo 'Estado A: login, ficha, generación y descarga de certificado aprobados.'
