#!/usr/bin/env bash
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source tests/lib/valk-http.sh
trap 'rm -rf "$tmp_dir"' EXIT
admin="$tmp_dir/admin"
login "$admin" "$admin_username" "$admin_password"
token="$(cat "${admin}.csrf")"
raw="$(payload LoadResultadosPaginado busqueda 99999991 iduniversidad '' idsede '' idcarrera '' fechavacunadesde '' fechavacunahasta '' numeropagina 1 tamanopagina 10 orderby 1)"
request() {
  local n="$1"
  curl -sS -b "$admin" -H "X-Valk-CSRF-Token: $token" --data-urlencode "rawdata=$raw" -o "$tmp_dir/body-$n" -w '%{http_code}' "$base_url/g" > "$tmp_dir/status-$n"
}
start="$(date +%s%N)"
for n in 1 2 3 4; do request "$n" & done
wait
end="$(date +%s%N)"
for n in 1 2 3 4; do [[ "$(cat "$tmp_dir/status-$n")" == 200 ]] || fail "lectura concurrente $n"; done
printf 'Lecturas con una misma sesión: 4 HTTP 200; tiempo conjunto %s ms. Sin comparación estadística.\n' "$(((end-start)/1000000))"
