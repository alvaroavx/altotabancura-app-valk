#!/usr/bin/env bash
# Medición indicativa de consultas HTTP en laboratorio, sin imprimir datos clínicos.
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source tests/lib/valk-http.sh
trap 'rm -rf "$tmp_dir"' EXIT
[[ "${APP_ENV:-}" == local && "$base_url" =~ ^http://127\.0\.0\.1:[0-9]+$ ]] || fail 'solo laboratorio local'
admin="$tmp_dir/admin"; login "$admin" "$admin_username" "$admin_password"
for search in vacio fixture; do
  query=''; [[ "$search" == vacio ]] || query=99999991
  for n in {1..12}; do
    start="$(date +%s%N)"
    status="$(post "$admin" "$tmp_dir/body" LoadResultadosPaginado busqueda "$query" iduniversidad '' idsede '' idcarrera '' fechavacunadesde '' fechavacunahasta '' numeropagina 1 tamanopagina 10 orderby 1)"
    end="$(date +%s%N)"
    assert_status "$status" 200 "búsqueda $search"
    # Las dos primeras solicitudes son calentamiento y no entran en la muestra.
    (( n <= 2 )) || printf '%s\n' "$(( (end-start)/1000000 ))" >> "$tmp_dir/$search"
  done
  python3 - "$search" "$tmp_dir/$search" <<'PY'
import math, statistics, sys
values = sorted(int(x) for x in open(sys.argv[2], encoding='utf8'))
print(f'{sys.argv[1]}: n={len(values)}, mediana={statistics.median(values):.0f} ms, p95={values[math.ceil(.95*len(values))-1]} ms, min={values[0]} ms, max={values[-1]} ms')
PY
done
