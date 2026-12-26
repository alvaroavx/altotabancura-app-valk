#!/usr/bin/env bash
# Contrato negativo independiente: acciones administrativas no son accesibles
# por anónimos, alumnos ni docentes. Nunca invoca acciones con perfil autorizado.
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source tests/lib/valk-http.sh
trap 'rm -rf "$tmp_dir"' EXIT
[[ "${APP_ENV:-}" == local && "$base_url" =~ ^http://127\.0\.0\.1:[0-9]+$ ]] || fail 'solo laboratorio local'
prepare_accounts
anonymous="$tmp_dir/anonymous"; student="$tmp_dir/student"; teacher="$tmp_dir/teacher"
login "$student" 99999991 "$student_password"
login "$teacher" docente.prueba@local.test "${TEST_TEACHER_PASSWORD:-DocenteLocal2026!}"

actions=(VistaAdmin LoadAdmin LoadAlumnoForm LoadDocenteForm LoadDocenteAdmin LoadUsuario LoadDocente
 CreateModifyUsuario RemoveUsuario UserMessage LoadCarreraAdmin LoadCarreraForm CreateModifyCarrera RemoveCarrera
 LoadSedeAdmin LoadSedeForm CreateModifySede RemoveSede LoadUniversidadAdmin LoadUniversidadForm
 CreateModifyUniversidad RemoveUniversidad LoadVacunaAdmin LoadVacunaForm CreateModifyVacuna RemoveVacuna
 AddVaccine UserVaccine DetachVaccine)

for action in "${actions[@]}"; do
  # Proporciona todos los parámetros requeridos; las credenciales de perfil son
  # las que deben rechazar la operación antes de llegar al handler.
  args=(usuario 0 IdUsuario 0 IdUsuarioVacuna 0 IdVacuna 0 IdCarrera 0 IdSede 0 IdUniversidad 0
        Nombres x Apellidos x Username x Rut x FechaNacimiento 2000-01-01 Password x IdTipoUsuario 1
        Nombre x Vacuna x Lote x Numero 1 Fecha 2000-01-01 action x)
  for role in anonymous student teacher; do
    jar="${!role}"; expected=403; [[ "$role" != anonymous ]] || expected=401
    status="$(post "$jar" "$tmp_dir/response" "$action" "${args[@]}")"
    assert_status "$status" "$expected" "$action rechazada para $role"
  done
  pass "$action rechazada para anónimo, alumno y docente"
done
printf '\nResultado dispatcher: %d acciones, 87 rechazos verificados.\n' "$passed"
