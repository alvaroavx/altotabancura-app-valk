#!/usr/bin/env bash
# Descarga de certificados sin copia en disco (0b8f0e2): el PDF se reconstruye
# en memoria y solo la sesión que lo emitió puede descargarlo.
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source tests/lib/valk-http.sh
trap 'rm -rf "$tmp_dir"' EXIT

output_pdfs(){ docker exec "$VALK_TEST_WEB_CONTAINER" sh -c 'd="${APP_OUTPUT_DIR:-out/}"; case "$d" in /*) ;; *) d="/var/www/html/$d";; esac; find "$d" -maxdepth 1 -name "*.pdf" 2>/dev/null | wc -l' | tr -d '\r '; }
is_pdf(){ [[ "$(head -c 5 "$1")" == "%PDF-" ]]; }
emit(){ # emit <jar> <id-alumno> → imprime la ruta /o/<id>.pdf
  local status body="$tmp_dir/emit-$RANDOM"
  status="$(post "$1" "$body" GenerarCertificado idusuario "$2" multiple 0)"
  assert_status "$status" 200 "GenerarCertificado"
  grep -Eq "^$base_url/o/[a-f0-9]{32}\.pdf$" "$body" || fail "GenerarCertificado no devolvió una URL opaca"
  sed "s#^$base_url##" "$body"
}

prepare_accounts
student="$tmp_dir/student.jar"; other="$tmp_dir/other.jar"
student_id="$(scalar "SELECT IdUsuario FROM dbo.Usuario WHERE Username='99999991';")"
login "$student" 99999991 "$student_password"
login "$other" 99999992 "$student_password"

pdfs_before="$(output_pdfs)"
path="$(emit "$student" "$student_id")"
assert_status "$(get "$student" "$tmp_dir/d1.pdf" "$path")" 200 "primera descarga"
is_pdf "$tmp_dir/d1.pdf" || fail "la descarga no es un PDF"
pass "la sesión emisora descarga un PDF válido"

assert_status "$(get "$student" "$tmp_dir/d2.pdf" "$path")" 200 "segunda descarga"
is_pdf "$tmp_dir/d2.pdf" || fail "la segunda descarga no es un PDF"
pass "la sesión emisora puede descargar el mismo documento otra vez"

cp "$student" "$tmp_dir/tab.jar"
assert_status "$(get "$tmp_dir/tab.jar" "$tmp_dir/d3.pdf" "$path")" 200 "otra pestaña"
is_pdf "$tmp_dir/d3.pdf" || fail "la descarga desde otra pestaña no es un PDF"
pass "otra pestaña con la misma sesión descarga el documento"

[[ "$(output_pdfs)" == "$pdfs_before" ]] || fail "la emisión escribió PDF en la carpeta de salida"
pass "emitir y descargar no escribe PDF en disco"

status="$(get "$other" "$tmp_dir/x.bin" "$path")"; assert_status "$status" 404 "otro alumno"
! is_pdf "$tmp_dir/x.bin" || fail "otro alumno recibió bytes PDF"
pass "otro alumno recibe 404 sin bytes PDF"

status="$(get - "$tmp_dir/anon.bin" "$path")"; assert_status "$status" 401 "sin sesión"
! is_pdf "$tmp_dir/anon.bin" || fail "una petición sin sesión recibió bytes PDF"
pass "sin sesión recibe 401 sin bytes PDF"

first="$path"
for _ in $(seq 1 20); do last="$(emit "$student" "$student_id")"; done
assert_status "$(get "$student" "$tmp_dir/old.bin" "$first")" 404 "documento fuera de los últimos 20"
assert_status "$(get "$student" "$tmp_dir/last.pdf" "$last")" 200 "último documento"
is_pdf "$tmp_dir/last.pdf" || fail "el último documento no es un PDF"
pass "la sesión recuerda los últimos 20 documentos y descarta los anteriores"

status="$(post "$student" "$tmp_dir/logout" DeleteSesion)"; assert_status "$status" 200 "logout"
assert_status "$(get "$student" "$tmp_dir/after-logout.bin" "$last")" 401 "después de cerrar sesión"
pass "después de cerrar sesión el enlace responde 401"

rm -f "$student.csrf"
login "$student" 99999991 "$student_password"
assert_status "$(get "$student" "$tmp_dir/relogin.bin" "$last")" 404 "después de volver a ingresar"
pass "una sesión nueva no hereda los documentos de la anterior (se emite de nuevo)"

echo
echo "Resultado descarga de certificados: $passed comprobaciones aprobadas."
