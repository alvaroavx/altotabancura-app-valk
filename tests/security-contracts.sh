#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"

set -a
source .env
set +a

base_url="${APP_BASE_URL%/}"
admin_password="${TEST_ADMIN_PASSWORD:-AltoLocal2026!}"
student_password="${TEST_STUDENT_PASSWORD:-9999}"
teacher_password="${TEST_TEACHER_PASSWORD:-DocenteLocal2026!}"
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

    payload="$(make_payload "$action" "$@")"
    curl --silent --show-error \
        --cookie "$cookie_jar" --cookie-jar "$cookie_jar" \
        --output "$response_file" --write-out '%{http_code}' \
        --data-urlencode "rawdata=$payload" \
        "$base_url/g"
}

initialize_session() {
    local cookie_jar="$1"
    local headers_file="$2"
    curl --silent --show-error --dump-header "$headers_file" \
        --cookie-jar "$cookie_jar" --output /dev/null "$base_url/"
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
[[ "$base_url" == "http://127.0.0.1:8080" ]] || fail "La suite exige el laboratorio localhost"
./scripts/prepare-test-accounts.sh >/dev/null
pass "fixtures ficticios preparados"

cookie_headers="$tmp_dir/cookie-headers.txt"
cookie_contract="$tmp_dir/cookie-contract.cookies"
initialize_session "$cookie_contract" "$cookie_headers"
grep -Eiq '^Set-Cookie:.*HttpOnly' "$cookie_headers" || fail "cookie de sesión sin HttpOnly"
pass "cookie de sesión usa HttpOnly"
grep -Eiq '^Set-Cookie:.*SameSite=Lax' "$cookie_headers" || fail "cookie de sesión sin SameSite=Lax"
pass "cookie de sesión usa SameSite=Lax"

docker compose exec -T -w /var/www/html web php < tests/session-contract.php
pass "sesión inactiva expira de forma controlada"

guest_cookie="$tmp_dir/guest.cookies"
public_body="$tmp_dir/public.html"
status="$(post_action "$guest_cookie" "$public_body" LoadMidBlock init 1)"
assert_eq "200" "$status" "acción pública legítima permanece disponible"
assert_contains "$public_body" "Plataforma de Certificados" "acción pública conserva su respuesta HTML"

unknown_body="$tmp_dir/unknown.txt"
status="$(post_action "$guest_cookie" "$unknown_body" AccionQueNoExiste)"
assert_eq "404" "$status" "acción no registrada es rechazada"

for helper in IniciarSesion CrearCertificado CrearCertificadoTabla UniversidadSelectRework; do
    status="$(post_action "$guest_cookie" "$tmp_dir/helper.txt" "$helper")"
    assert_eq "404" "$status" "helper interno $helper no es despachable"
done

status="$(post_action "$guest_cookie" "$tmp_dir/guest-admin.html" LoadAdmin)"
assert_eq "401" "$status" "LoadAdmin anónimo requiere autenticación"

student_cookie="$tmp_dir/student.cookies"
initialize_session "$student_cookie" "$tmp_dir/student-initial-headers.txt"
student_session_before="$(session_id_from_cookie "$student_cookie")"
login "$student_cookie" 99999991 "$student_password"
student_session_after="$(session_id_from_cookie "$student_cookie")"
assert_ne "$student_session_before" "$student_session_after" "login regenera el identificador de sesión"
status="$(post_action "$student_cookie" "$tmp_dir/student-admin.html" LoadAdmin)"
assert_eq "403" "$status" "alumno no puede ejecutar LoadAdmin"

status="$(post_action "$student_cookie" "$tmp_dir/logout.html" DeleteSesion)"
assert_eq "200" "$status" "logout autenticado responde correctamente"
status="$(post_action "$student_cookie" "$tmp_dir/after-logout.html" LoadAdmin)"
assert_eq "401" "$status" "logout elimina la identidad autenticada"

teacher_cookie="$tmp_dir/teacher.cookies"
login "$teacher_cookie" docente.prueba@local.test "$teacher_password"
status="$(post_action "$teacher_cookie" "$tmp_dir/teacher-admin.html" LoadAdmin)"
assert_eq "403" "$status" "docente no puede ejecutar LoadAdmin"

admin_cookie="$tmp_dir/admin.cookies"
login "$admin_cookie" alvaro@avx.cl "$admin_password"
admin_body="$tmp_dir/admin.html"
status="$(post_action "$admin_cookie" "$admin_body" LoadAdmin)"
assert_eq "200" "$status" "administrador conserva acceso a LoadAdmin"
assert_contains "$admin_body" "Nuevo Alumno" "administrador conserva la respuesta legítima"

printf '\nResultado seguridad: %d comprobaciones aprobadas.\n' "$tests_passed"
