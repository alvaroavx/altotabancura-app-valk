#!/usr/bin/env bash
# F-05 parcial: dosis de un alumno y catálogo de vacunas desde administración.
# Cubre los arreglos 1 (dosis nueva editable), 2 (lote vacío), 3 (etiqueta de
# dosis y encabezado) y 8 (tamaño de página) de 70107b2.
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source tests/lib/valk-http.sh

run_id="$(date +%s)$RANDOM"
qa_vaccine="Valk QA $run_id"
student_id=""; provisional_id=""; qa_id=""
cleanup(){
  [[ -z "$provisional_id" ]] || scalar "DELETE FROM dbo.UsuarioVacuna WHERE IdUsuarioVacuna=$provisional_id;" >/dev/null 2>&1 || true
  [[ ! "$qa_id" =~ ^[0-9]+$ ]] || scalar "DELETE FROM dbo.Vacuna WHERE IdVacuna=$qa_id AND NOT EXISTS(SELECT 1 FROM dbo.UsuarioVacuna WHERE IdVacuna=$qa_id);" >/dev/null 2>&1 || true
  rm -rf "$tmp_dir"
}
trap cleanup EXIT

prepare_accounts
admin="$tmp_dir/admin.jar"; student="$tmp_dir/student.jar"
login "$admin" "$admin_username" "$admin_password"
student_id="$(scalar "SELECT IdUsuario FROM dbo.Usuario WHERE Username='99999991';")"
[[ "$student_id" =~ ^[0-9]+$ ]] || fail "no existe el alumno de prueba 99999991"
doses_before="$(scalar "SELECT COUNT(*) FROM dbo.UsuarioVacuna WHERE IdUsuario=$student_id;")"
(( doses_before >= 1 )) || fail "el fixture 99999991 no tiene dosis: ejecutar scripts/prepare-test-accounts.sh"
pass "el fixture 99999991 tiene $doses_before dosis"

# --- Arreglo 1: dosis agregada desde la ficha ---------------------------------
status="$(post "$admin" "$tmp_dir/uv-new" UserVaccine IdUsuarioVacuna 0 IdVacuna 0 IdUsuario "$student_id" Numero 0 Fecha '')"
assert_status "$status" 200 "UserVaccine crea la dosis provisional"
provisional_id="$(scalar "SELECT MAX(IdUsuarioVacuna) FROM dbo.UsuarioVacuna WHERE IdUsuario=$student_id;")"
(( $(scalar "SELECT COUNT(*) FROM dbo.UsuarioVacuna WHERE IdUsuario=$student_id;") == doses_before + 1 )) || fail "no se creó la dosis provisional"
pass "UserVaccine con id 0 crea una dosis provisional"

# Caracterización del comportamiento existente: insertar la fila desde la UI
# persiste inmediatamente una dosis sin información, antes de guardar la ficha.
placeholder="$(scalar "SELECT COUNT(*) FROM dbo.UsuarioVacuna uv JOIN dbo.Vacuna v ON v.IdVacuna=uv.IdVacuna WHERE uv.IdUsuarioVacuna=$provisional_id AND v.Vacuna=N'SIN INFORMACIÓN' AND uv.Fecha=CONVERT(date,GETDATE());")"
[[ "$placeholder" == 1 ]] || fail "no se observó la dosis SIN INFORMACIÓN persistida inmediatamente con fecha actual"
pass "la dosis SIN INFORMACIÓN se persiste inmediatamente antes de guardar la ficha"

status="$(post "$admin" "$tmp_dir/add" AddVaccine IdUsuario "$student_id")"
assert_status "$status" 200 "AddVaccine dibuja la fila"
grep -Fq "data-idusuariovacuna=\"$provisional_id\"" "$tmp_dir/add" || fail "AddVaccine no dibuja la dosis provisional"
for field in numero fecha; do
  grep -Eq "name=\"$field\"[^>]*onchange=\"\\\$\.UpdateVaccine\(this\)\"" "$tmp_dir/add" \
    || fail "el campo $field de la dosis nueva no marca la fila como editada"
done
pass "la dosis nueva marca como editados su número y su fecha (arreglo 1)"

vaccine_id="$(scalar "SELECT IdVacuna FROM dbo.UsuarioVacuna WHERE IdUsuarioVacuna=$provisional_id;")"
status="$(post "$admin" "$tmp_dir/uv-save" UserVaccine IdUsuarioVacuna "$provisional_id" IdVacuna "$vaccine_id" IdUsuario "$student_id" Numero 4 Fecha 2020-01-15)"
assert_status "$status" 200 "UserVaccine guarda la dosis"
[[ "$(scalar "SELECT CONCAT(Numero,'|',CONVERT(char(10),Fecha,23)) FROM dbo.UsuarioVacuna WHERE IdUsuarioVacuna=$provisional_id;")" == "4|2020-01-15" ]] \
  || fail "no se guardaron el número y la fecha de la dosis"
pass "guardar una dosis cambiando solo número y fecha persiste en SQL"

# --- Arreglo 3: etiqueta de dosis y encabezado --------------------------------
login "$student" 99999991 "$student_password"
status="$(post "$student" "$tmp_dir/vista" VistaAlumno)"
assert_status "$status" 200 "VistaAlumno"
# Independiente del marcado: el rediseño agrega atributos y etiquetas por celda.
grep -Eq '<th[^>]*>Observación</th>' "$tmp_dir/vista" || fail "la tabla de vacunas no titula la columna Observación"
pass "la ficha del alumno titula la columna Observación"
grep -Eq '>4ª dosis<' "$tmp_dir/vista" || fail "la cuarta dosis no se rotula como 4ª dosis"
[[ "$(grep -oE '>[^<]*dosis<' "$tmp_dir/vista" | sort | uniq -d | wc -l)" == 0 ]] || fail "hay etiquetas de dosis repetidas"
pass "la cuarta dosis se rotula 4ª dosis y no repite la etiqueta anterior (arreglo 3)"

status="$(post "$admin" "$tmp_dir/uv-del" DetachVaccine IdUsuarioVacuna "$provisional_id")"
assert_status "$status" 200 "DetachVaccine"
[[ "$(scalar "SELECT COUNT(*) FROM dbo.UsuarioVacuna WHERE IdUsuarioVacuna=$provisional_id;")" == 0 ]] || fail "DetachVaccine no eliminó la dosis"
provisional_id=""
[[ "$(scalar "SELECT COUNT(*) FROM dbo.UsuarioVacuna WHERE IdUsuario=$student_id;")" == "$doses_before" ]] || fail "el alumno no quedó con sus dosis originales"
pass "DetachVaccine elimina solo la dosis provisional"

# --- Arreglo 2: vacuna sin lote ------------------------------------------------
status="$(post "$admin" "$tmp_dir/vac-new" CreateModifyVacuna IdVacuna 0 Vacuna "$qa_vaccine" Lote '')"
assert_status "$status" 200 "CreateModifyVacuna crea la vacuna QA"
qa_id="$(scalar "SELECT MAX(IdVacuna) FROM dbo.Vacuna WHERE Vacuna='$qa_vaccine';")"
[[ "$qa_id" =~ ^[0-9]+$ ]] || fail "no se creó la vacuna QA"
status="$(post "$admin" "$tmp_dir/vac-admin" LoadVacunaAdmin)"
assert_status "$status" 200 "LoadVacunaAdmin"
row="$(tr -d '\n' < "$tmp_dir/vac-admin" | grep -o "<tr class=\"formulario\" data-idvacuna=\"$qa_id\">.*" | sed 's#</tr>.*##')"
[[ -n "$row" ]] || fail "la vacuna QA no aparece en el catálogo"
grep -Fq '<span class="view">Sin lote</span>' <<< "$row" || fail "la vacuna sin lote no muestra 'Sin lote'"
grep -Eq 'name="folio" value="" data-original=""' <<< "$row" || fail "el campo de lote de una vacuna sin lote no queda vacío"
pass "una vacuna sin lote muestra 'Sin lote' pero su campo de edición queda vacío (arreglo 2)"

status="$(post "$admin" "$tmp_dir/vac-upd" CreateModifyVacuna IdVacuna "$qa_id" Vacuna "$qa_vaccine editada" Lote '')"
assert_status "$status" 200 "CreateModifyVacuna edita la vacuna QA"
[[ "$(scalar "SELECT CONCAT(Vacuna,'|',ISNULL(Folio,'<null>')) FROM dbo.Vacuna WHERE IdVacuna=$qa_id;")" == "$qa_vaccine editada|" ]] \
  || fail "editar la vacuna sin lote cambió el lote"
pass "editar una vacuna sin lote no guarda el texto 'Sin lote'"

# --- Arreglo 8: tamaño de página ----------------------------------------------
search=(busqueda 99999991 iduniversidad '' idsede '' idcarrera '' fechavacunadesde '' fechavacunahasta '' numeropagina 1 orderby '')
status="$(post "$admin" "$tmp_dir/pag-10" LoadPaginacion "${search[@]}" tamanopagina 10)"; assert_status "$status" 200 "LoadPaginacion 10"
for size in 0 x -5 7; do
  status="$(post "$admin" "$tmp_dir/pag-$size" LoadPaginacion "${search[@]}" tamanopagina "$size")"
  assert_status "$status" 200 "LoadPaginacion con tamaño $size"
  cmp -s "$tmp_dir/pag-10" "$tmp_dir/pag-$size" || fail "LoadPaginacion con tamaño $size no se comporta como 10"
  status="$(post "$admin" "$tmp_dir/res-$size" LoadResultadosPaginado "${search[@]}" tamanopagina "$size")"
  assert_status "$status" 200 "LoadResultadosPaginado con tamaño $size"
  grep -Fq 'Prueba Uno' "$tmp_dir/res-$size" || fail "LoadResultadosPaginado con tamaño $size no devuelve al alumno buscado"
done
pass "tamaños de página inválidos (0, x, -5, 7) se tratan como 10 en paginación y resultados (arreglo 8)"

echo
echo "Resultado administración de vacunas: $passed comprobaciones aprobadas."
