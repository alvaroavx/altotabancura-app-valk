#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"

database_override="${APP_DB_NAME:-}"
base_url_override="${APP_BASE_URL:-}"
set -a
source .env
set +a
[[ -z "$database_override" ]] || APP_DB_NAME="$database_override"
[[ -z "$base_url_override" ]] || APP_BASE_URL="$base_url_override"

source tests/lib/require-disposable.sh
valk_require_disposable

base_url="${APP_BASE_URL%/}"
admin_password="${TEST_ADMIN_PASSWORD:-AltoLocal2026!}"
student_password="${TEST_STUDENT_PASSWORD:-9999}"
teacher_password="${TEST_TEACHER_PASSWORD:-DocenteLocal2026!}"
admin_username="${TEST_ADMIN_USERNAME:-admin.prueba@local.test}"
tmp_dir="$(mktemp -d)"
tests_passed=0
trap 'rm -rf "$tmp_dir"' EXIT

pass() {
    tests_passed=$((tests_passed + 1))
    printf 'ok %02d - %s\n' "$tests_passed" "$1"
}

fail() {
    printf 'not ok - %s\n' "$1" >&2
    exit 1
}

assert_eq() {
    local expected="$1"
    local actual="$2"
    local description="$3"
    [[ "$actual" == "$expected" ]] || fail "$description (esperado: $expected; recibido: $actual)"
    pass "$description"
}

assert_ne() {
    local unexpected="$1"
    local actual="$2"
    local description="$3"
    [[ "$actual" != "$unexpected" ]] || fail "$description"
    pass "$description"
}

assert_contains() {
    local file="$1"
    local text="$2"
    local description="$3"
    grep -Fq "$text" "$file" || fail "$description"
    pass "$description"
}

make_payload() {
    local action="$1"
    shift
    local raw="<njong>valk<alvax>${action}"

    while (( $# >= 2 )); do
        raw+="<njong>$1<alvax>$2"
        shift 2
    done

    raw+="<njong>edward<alvax>0<njong>load<alvax>dashboard<njong>idload<alvax>1<njong>media<alvax>1280"
    RAW_PAYLOAD="$raw" php -r 'echo base64_encode(rawurlencode(getenv("RAW_PAYLOAD")));'
}

post_action() {
    local cookie_jar="$1"
    local response_file="$2"
    local action="$3"
    shift 3
    local payload
    local csrf_mode="${VALK_TEST_CSRF_MODE:-valid}"
    local csrf_file="${cookie_jar}.csrf"
    local headers_file="${response_file}.headers"
    local csrf_token=""
    local response_token

    payload="$(make_payload "$action" "$@")"
    if [[ "$csrf_mode" == "valid" ]]; then
        if [[ ! -s "$csrf_file" ]]; then
            initialize_session "$cookie_jar" "$tmp_dir/auto-headers.txt"
        fi
        csrf_token="$(cat "$csrf_file")"
    elif [[ "$csrf_mode" == "invalid" ]]; then
        csrf_token="token-invalido"
    fi

    curl_args=(
        --silent --show-error
        --cookie "$cookie_jar" --cookie-jar "$cookie_jar"
        --dump-header "$headers_file"
        --output "$response_file" --write-out '%{http_code}'
        --data-urlencode "rawdata=$payload"
    )
    if [[ -n "$csrf_token" ]]; then
        curl_args+=(--header "X-Valk-CSRF-Token: $csrf_token")
    fi

    local status
    status="$(curl "${curl_args[@]}" "$base_url/g")"
    response_token="$(awk 'BEGIN {IGNORECASE=1} /^X-Valk-CSRF-Token:/ {gsub("\\r", "", $2); print $2}' "$headers_file" | tail -n 1)"
    if [[ -n "$response_token" && "$csrf_mode" == "valid" ]]; then
        printf '%s' "$response_token" > "$csrf_file"
    fi
    printf '%s' "$status"
}

initialize_session() {
    local cookie_jar="$1"
    local headers_file="$2"
    local home_file="${cookie_jar}.home"
    local csrf_token
    curl --silent --show-error --dump-header "$headers_file" \
        --cookie "$cookie_jar" --cookie-jar "$cookie_jar" --output "$home_file" "$base_url/"
    csrf_token="$(sed -n 's/.*<meta name="valk-csrf-token" content="\([^"]*\)".*/\1/p' "$home_file" | head -n 1)"
    [[ -n "$csrf_token" ]] || fail "No se pudo obtener el token CSRF inicial"
    printf '%s' "$csrf_token" > "${cookie_jar}.csrf"
}

session_id_from_cookie() {
    local cookie_jar="$1"
    awk '$6 == "PHPSESSID" {print $7}' "$cookie_jar" | tail -n 1
}

login() {
    local cookie_jar="$1"
    local username="$2"
    local password="$3"
    local response_file="$tmp_dir/login-response.html"
    local status

    if [[ ! -s "$cookie_jar" ]]; then
        initialize_session "$cookie_jar" "$tmp_dir/login-headers.txt"
    fi

    status="$(post_action "$cookie_jar" "$response_file" Autentificar \
        usuario "$username" pass "$password" redsocial 1)"
    [[ "$status" == "200" ]] || fail "login de $username responde HTTP $status"
    grep -Fq '$.LoadMidBlock(2)' "$response_file" || fail "login de $username no inició sesión"
}

[[ "${APP_ENV:-}" == "local" ]] || fail "La suite sólo puede ejecutarse con APP_ENV=local"
[[ "$base_url" =~ ^http://127\.0\.0\.1:[0-9]+$ ]] || fail "La suite exige el laboratorio localhost"
if [[ "${SKIP_PREPARE_TEST_ACCOUNTS:-0}" != 1 ]]; then ./scripts/prepare-test-accounts.sh >/dev/null; fi
pass "fixtures ficticios preparados"

cookie_headers="$tmp_dir/cookie-headers.txt"
cookie_contract="$tmp_dir/cookie-contract.cookies"
initialize_session "$cookie_contract" "$cookie_headers"
grep -Eiq '^Set-Cookie:.*HttpOnly' "$cookie_headers" || fail "cookie de sesión sin HttpOnly"
pass "cookie de sesión usa HttpOnly"
grep -Eiq '^Set-Cookie:.*SameSite=Lax' "$cookie_headers" || fail "cookie de sesión sin SameSite=Lax"
pass "cookie de sesión usa SameSite=Lax"

docker exec -i -w /var/www/html "$VALK_TEST_WEB_CONTAINER" php < tests/session-contract.php
pass "sesión inactiva y token CSRF se controlan correctamente"

csrf_negative_cookie="$tmp_dir/csrf-negative.cookies"
initialize_session "$csrf_negative_cookie" "$tmp_dir/csrf-negative-headers.txt"
status="$(VALK_TEST_CSRF_MODE=missing post_action "$csrf_negative_cookie" "$tmp_dir/csrf-missing.html" Autentificar \
    usuario 99999991 pass "$student_password" redsocial 1)"
assert_eq "403" "$status" "login rechaza token CSRF ausente"
status="$(VALK_TEST_CSRF_MODE=invalid post_action "$csrf_negative_cookie" "$tmp_dir/csrf-invalid.html" Autentificar \
    usuario 99999991 pass "$student_password" redsocial 1)"
assert_eq "403" "$status" "login rechaza token CSRF inválido"

guest_cookie="$tmp_dir/guest.cookies"
public_body="$tmp_dir/public.html"
status="$(post_action "$guest_cookie" "$public_body" LoadMidBlock init 1)"
assert_eq "200" "$status" "acción pública legítima permanece disponible"
assert_contains "$public_body" 'id="user_login"' "acción pública conserva su respuesta HTML"

status="$(curl --silent --show-error --output "$tmp_dir/static.js" --write-out '%{http_code}' \
    "$base_url/valk/js/v1.0/valk.core.js")"
assert_eq "200" "$status" "recurso JavaScript público permanece disponible"
assert_contains "$tmp_dir/static.js" "ajaxSend" "recurso estático se sirve como contenido y no se ejecuta"

for internal_path in test.php valk/test.php log.txt valk/loader.php; do
    status="$(curl --silent --show-error --output "$tmp_dir/internal.txt" --write-out '%{http_code}' \
        "$base_url/$internal_path")"
    assert_eq "404" "$status" "ruta interna /$internal_path no es pública"
done

for traversal_path in 'o/..%2Findex.php' 'o/%2e%2e%2findex.php' 'res/%2e%2e%2findex.php'; do
    status="$(curl --path-as-is --silent --show-error --output "$tmp_dir/traversal.txt" --write-out '%{http_code}' \
        "$base_url/$traversal_path")"
    assert_eq "404" "$status" "ruta manipulada /$traversal_path es rechazada"
done

status="$(curl --silent --show-error --output "$tmp_dir/g-get.txt" --write-out '%{http_code}' "$base_url/g")"
assert_eq "400" "$status" "dispatcher rechaza método GET"

unknown_body="$tmp_dir/unknown.txt"
status="$(post_action "$guest_cookie" "$unknown_body" AccionQueNoExiste)"
assert_eq "404" "$status" "acción no registrada es rechazada"

for helper in IniciarSesion CrearCertificado CrearCertificadoTabla UniversidadSelectRework; do
    status="$(post_action "$guest_cookie" "$tmp_dir/helper.txt" "$helper")"
    assert_eq "404" "$status" "helper interno $helper no es despachable"
done

for debug_action in DatosSesion CleanCache WDTest; do
    status="$(post_action "$guest_cookie" "$tmp_dir/debug.txt" "$debug_action")"
    assert_eq "404" "$status" "acción interna $debug_action no es despachable"
done

status="$(post_action "$guest_cookie" "$tmp_dir/guest-admin.html" LoadAdmin)"
assert_eq "401" "$status" "LoadAdmin anónimo requiere autenticación"

student_cookie="$tmp_dir/student.cookies"
initialize_session "$student_cookie" "$tmp_dir/student-initial-headers.txt"
student_session_before="$(session_id_from_cookie "$student_cookie")"
student_csrf_before="$(cat "${student_cookie}.csrf")"
login "$student_cookie" 99999991 "$student_password"
student_session_after="$(session_id_from_cookie "$student_cookie")"
student_csrf_after="$(cat "${student_cookie}.csrf")"
assert_ne "$student_session_before" "$student_session_after" "login regenera el identificador de sesión"
assert_ne "$student_csrf_before" "$student_csrf_after" "login rota el token CSRF"
status="$(post_action "$student_cookie" "$tmp_dir/student-admin.html" LoadAdmin)"
assert_eq "403" "$status" "alumno no puede ejecutar LoadAdmin"
status="$(post_action "$student_cookie" "$tmp_dir/student-admin-write.html" CreateModifyUniversidad \
    IdUniversidad 0 Nombre "Intento no autorizado")"
assert_eq "403" "$status" "alumno no puede ejecutar un CRUD administrativo"

status="$(VALK_TEST_CSRF_MODE=missing post_action "$student_cookie" "$tmp_dir/logout-missing-csrf.html" DeleteSesion)"
assert_eq "403" "$status" "logout rechaza token CSRF ausente"
status="$(post_action "$student_cookie" "$tmp_dir/student-still-active.html" VistaAlumno)"
assert_eq "200" "$status" "CSRF inválido no destruye la sesión legítima"
student_csrf_before_logout="$(cat "${student_cookie}.csrf")"
status="$(post_action "$student_cookie" "$tmp_dir/logout.html" DeleteSesion)"
assert_eq "200" "$status" "logout autenticado responde correctamente"
student_csrf_after_logout="$(cat "${student_cookie}.csrf")"
assert_ne "$student_csrf_before_logout" "$student_csrf_after_logout" "logout rota el token CSRF"
status="$(post_action "$student_cookie" "$tmp_dir/after-logout.html" LoadAdmin)"
assert_eq "401" "$status" "logout elimina la identidad autenticada"

teacher_cookie="$tmp_dir/teacher.cookies"
login "$teacher_cookie" docente.prueba@local.test "$teacher_password"
status="$(post_action "$teacher_cookie" "$tmp_dir/teacher-admin.html" LoadAdmin)"
assert_eq "403" "$status" "docente no puede ejecutar LoadAdmin"

admin_cookie="$tmp_dir/admin.cookies"
login "$admin_cookie" "$admin_username" "$admin_password"
admin_body="$tmp_dir/admin.html"
status="$(post_action "$admin_cookie" "$admin_body" LoadAdmin)"
assert_eq "200" "$status" "administrador conserva acceso a LoadAdmin"
assert_contains "$admin_body" "Busca un alumno para consultar su ficha" "administrador conserva la respuesta legítima"

printf '\nResultado seguridad: %d comprobaciones aprobadas.\n' "$tests_passed"
