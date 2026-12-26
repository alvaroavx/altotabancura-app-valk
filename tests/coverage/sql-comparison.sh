#!/usr/bin/env bash
# Compara un contrato de lectura y una escritura con rollback en la copia propia.
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source tests/lib/valk-http.sh
needs_restore=0
cleanup(){
  local status=$?
  trap - EXIT
  if (( needs_restore )); then
    admin_sql -i /dev/stdin < database/migrations/002_rendimiento_consultas.sql >/dev/null && admin_sql -i /dev/stdin < database/migrations/003_correccion_busqueda.sql >/dev/null || { echo 'ERROR: no se restituyeron migraciones en la copia.' >&2; status=1; }
  fi
  rm -rf "$tmp_dir"
  exit "$status"
}
trap cleanup EXIT
read_contract(){ admin_sql -h -1 -W -Q "SET NOCOUNT ON; EXEC dbo.spSel_Usuario_Rut @Rut='99999991';" > "$1"; }
read_contract "$tmp_dir/003"
./tests/coverage/write-benchmark.sh > "$tmp_dir/with-index"
needs_restore=1
admin_sql -i /dev/stdin < database/migrations/002_rendimiento_consultas_reversa.sql >/dev/null
read_contract "$tmp_dir/original"
./tests/coverage/write-benchmark.sh > "$tmp_dir/without-index"
admin_sql -i /dev/stdin < database/migrations/002_rendimiento_consultas.sql >/dev/null
read_contract "$tmp_dir/002"
admin_sql -i /dev/stdin < database/migrations/003_correccion_busqueda.sql >/dev/null
needs_restore=0
cmp -s "$tmp_dir/original" "$tmp_dir/002" && cmp -s "$tmp_dir/002" "$tmp_dir/003" || fail 'el contrato de consulta por RUT del fixture difiere'
echo 'Consulta por RUT de un fixture: resultados iguales antes, con 002 y con 003.'
printf 'Con índices: '; cat "$tmp_dir/with-index"
printf 'Sin índices: '; cat "$tmp_dir/without-index"
echo 'Diez muestras incluyen proceso y conexión; no determinan regresión significativa ni cubren todos los cambios de búsqueda.'
