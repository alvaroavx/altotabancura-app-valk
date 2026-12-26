#!/usr/bin/env bash
# Mide actualización de una dosis propia dentro de transacciones revertidas.
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source tests/lib/valk-http.sh
trap 'rm -rf "$tmp_dir"' EXIT
id="$(scalar "SELECT TOP(1) uv.IdUsuarioVacuna FROM dbo.UsuarioVacuna uv JOIN dbo.ValkTestFixture f ON f.Kind='user' AND f.FixtureKey='99999991' AND f.EntityId=uv.IdUsuario ORDER BY uv.IdUsuarioVacuna;")"
[[ "$id" =~ ^[0-9]+$ ]] || fail 'no se identificó la dosis propia'
before="$(scalar "SELECT CONVERT(char(10),Fecha,23) FROM dbo.UsuarioVacuna WHERE IdUsuarioVacuna=$id;")"
for n in {1..12}; do
  start="$(date +%s%N)"
  admin_sql -Q "SET XACT_ABORT ON; BEGIN TRAN; UPDATE dbo.UsuarioVacuna SET Fecha=DATEADD(day,1,Fecha) WHERE IdUsuarioVacuna=$id; IF @@ROWCOUNT<>1 THROW 51000,'Dosis no identificada.',1; ROLLBACK;" >/dev/null
  end="$(date +%s%N)"
  (( n <= 2 )) || printf '%s\n' "$(((end-start)/1000000))" >> "$tmp_dir/timings"
done
after="$(scalar "SELECT CONVERT(char(10),Fecha,23) FROM dbo.UsuarioVacuna WHERE IdUsuarioVacuna=$id;")"
[[ "$before" == "$after" ]] || fail 'la fecha de la dosis cambió tras rollback'
python3 - "$tmp_dir/timings" <<'PY'
import math, statistics, sys
values=sorted(int(v) for v in open(sys.argv[1], encoding='utf8'))
print(f'Escritura SQL con rollback (incluye proceso y conexión): n={len(values)}, mediana={statistics.median(values):.0f} ms, p95={values[math.ceil(.95*len(values))-1]} ms, rango={values[0]}–{values[-1]} ms.')
PY
