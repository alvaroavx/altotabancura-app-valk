#!/usr/bin/env bash
# CRUD en la copia propia: los identificadores se capturan antes de borrar.
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source tests/lib/valk-http.sh
site=''; career=''; student=''; teacher=''
cleanup(){
  for id in "$student" "$teacher"; do [[ ! "$id" =~ ^[0-9]+$ ]] || scalar "DELETE dbo.Usuario WHERE IdUsuario=$id;" >/dev/null 2>&1 || true; done
  [[ ! "$site" =~ ^[0-9]+$ ]] || scalar "DELETE dbo.Sede WHERE IdSede=$site;" >/dev/null 2>&1 || true
  [[ ! "$career" =~ ^[0-9]+$ ]] || scalar "DELETE dbo.Carrera WHERE IdCarrera=$career;" >/dev/null 2>&1 || true
  rm -rf "$tmp_dir"
}
trap cleanup EXIT
prepare_accounts
admin="$tmp_dir/admin"; login "$admin" "$admin_username" "$admin_password"
suffix="${VALK_TEST_RUN_ID:0:12}"; career_name="QA carrera $suffix"; site_name="QA sede $suffix"; teacher_user="qa.$suffix@local.test"
university="$(scalar "SELECT EntityId FROM dbo.ValkTestFixture WHERE Kind='university' AND FixtureKey='A';")"
[[ "$university" =~ ^[0-9]+$ ]] || fail 'universidad propia ausente'
[[ "$(scalar "SELECT (SELECT COUNT(*) FROM dbo.Carrera WHERE Nombre='$career_name')+(SELECT COUNT(*) FROM dbo.Sede WHERE Nombre='$site_name')+(SELECT COUNT(*) FROM dbo.Usuario WHERE Username IN ('$teacher_user','99999980') OR Rut='99.999.980-1');")" == 0 ]] || fail 'colisión de datos de prueba'
status="$(post "$admin" "$tmp_dir/career" CreateModifyCarrera IdCarrera 0 Nombre "$career_name")"; assert_status "$status" 200 'crear carrera'
career="$(scalar "SELECT IdCarrera FROM dbo.Carrera WHERE Nombre='$career_name';")"; [[ "$career" =~ ^[0-9]+$ ]] || fail 'no se creó carrera'
status="$(post "$admin" "$tmp_dir/career-edit" CreateModifyCarrera IdCarrera "$career" Nombre "$career_name editada")"; assert_status "$status" 200 'editar carrera'
[[ "$(scalar "SELECT Nombre FROM dbo.Carrera WHERE IdCarrera=$career;")" == "$career_name editada" ]] || fail 'carrera no persistió'
pass 'alta y edición de carrera persisten'
status="$(post "$admin" "$tmp_dir/site" CreateModifySede IdSede 0 IdUniversidad "$university" Nombre "$site_name")"; assert_status "$status" 200 'crear sede'
site="$(scalar "SELECT IdSede FROM dbo.Sede WHERE Nombre='$site_name' AND IdUniversidad=$university;")"; [[ "$site" =~ ^[0-9]+$ ]] || fail 'no se creó sede'
status="$(post "$admin" "$tmp_dir/site-edit" CreateModifySede IdSede "$site" IdUniversidad "$university" Nombre "$site_name editada")"; assert_status "$status" 200 'editar sede'
[[ "$(scalar "SELECT Nombre FROM dbo.Sede WHERE IdSede=$site;")" == "$site_name editada" ]] || fail 'sede no persistió'
pass 'alta y edición de sede persisten'
for profile in 1 2; do
  username=99999980; [[ "$profile" == 1 ]] || username="$teacher_user"
  status="$(post "$admin" "$tmp_dir/user-$profile" CreateModifyUsuario IdUsuario 0 Nombres QA Apellidos Inicial Username "$username" Rut 99.999.980-1 FechaNacimiento 01-01-2000 IdCarrera "$career" IdSede "$site" Password ClaveLocal2026 IdTipoUsuario "$profile")"; assert_status "$status" 200 'crear usuario'
  id="$(scalar "SELECT IdUsuario FROM dbo.Usuario WHERE Username='$username';")"; [[ "$id" =~ ^[0-9]+$ ]] || fail 'no se creó usuario'
  if [[ "$profile" == 1 ]]; then student="$id"; else teacher="$id"; fi
  status="$(post "$admin" "$tmp_dir/user-edit-$profile" CreateModifyUsuario IdUsuario "$id" Nombres QA Apellidos Editado Username "$username" Rut 99.999.980-1 FechaNacimiento 01-01-2000 IdCarrera "$career" IdSede "$site" Password '' IdTipoUsuario "$profile")"; assert_status "$status" 200 'editar usuario'
  [[ "$(scalar "SELECT Apellidos FROM dbo.Usuario WHERE IdUsuario=$id;")" == Editado ]] || fail 'edición de usuario no persistió'
  status="$(post "$admin" "$tmp_dir/invalid-$profile" RemoveUsuario)"; assert_status "$status" 400 'eliminar sin parámetro'
  [[ "$(scalar "SELECT IdEstado FROM dbo.Usuario WHERE IdUsuario=$id;")" == 1 ]] || fail 'solicitud inválida modificó usuario'
  status="$(post "$admin" "$tmp_dir/user-remove-$profile" RemoveUsuario IdUsuario "$id")"; assert_status "$status" 200 'eliminar usuario'
  [[ "$(scalar "SELECT e.Nombre FROM dbo.Usuario u JOIN dbo.Estado e ON e.IdEstado=u.IdEstado WHERE u.IdUsuario=$id;")" == Removido ]] || fail 'usuario no quedó removido'
  pass "alta, edición, rechazo inválido y eliminación lógica de perfil $profile"
done
for type in Sede Carrera; do
  if [[ "$type" == Sede ]]; then id="$site"; else id="$career"; fi
  status="$(post "$admin" "$tmp_dir/remove-$type" "Remove$type" "Id$type" "$id")"; assert_status "$status" 200 "eliminar $type"
  [[ "$(scalar "SELECT e.Nombre FROM dbo.$type c JOIN dbo.Estado e ON e.IdEstado=c.IdEstado WHERE c.Id$type=$id;")" == Removido ]] || fail "$type no quedó removida"
done
pass 'eliminación lógica de sede y carrera'
printf 'Resultado CRUD adicional: %d comprobaciones aprobadas.\n' "$passed"
