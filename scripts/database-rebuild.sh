#!/usr/bin/env bash
set -Eeuo pipefail
trap 'echo "ERROR: reconstrucción falló en la línea $LINENO; la base desechable se conserva para diagnóstico." >&2' ERR

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"
target_db="${1:-alto_tabancura_disposable_rebuild}"
mode="${2:-baseline}"

if [[ ! "$target_db" =~ ^alto_tabancura_disposable_[A-Za-z0-9_]+$ ]]; then
    echo "ERROR: la base debe comenzar con alto_tabancura_disposable_." >&2; exit 2
fi
if [[ "$mode" != baseline && "$mode" != valk11 ]]; then
    echo "Uso: $0 alto_tabancura_disposable_<nombre> [baseline|valk11]" >&2; exit 2
fi

set -a; source .env; set +a
[[ "${APP_ENV:-}" == local ]] || { echo "ERROR: reconstrucción sólo local." >&2; exit 1; }
[[ "$APP_DB_USER" =~ ^[A-Za-z][A-Za-z0-9_]{2,63}$ ]] || { echo "ERROR: APP_DB_USER inválido." >&2; exit 1; }

admin_password="${TEST_ADMIN_PASSWORD:-AdminLocal2026!}"
teacher_password="${TEST_TEACHER_PASSWORD:-DocenteLocal2026!}"
student_password="${TEST_STUDENT_PASSWORD:-AlumnoLocal2026!}"
for password in "$admin_password" "$teacher_password" "$student_password"; do
    [[ "$password" =~ ^[A-Za-z0-9!@#%+._-]{8,64}$ ]] || { echo "ERROR: contraseña local contiene caracteres no admitidos por el instalador." >&2; exit 1; }
done

server_sqlcmd=(docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver \
    /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b)
db_sqlcmd=("${server_sqlcmd[@]}" -d "$target_db")

existing="$("${server_sqlcmd[@]}" -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name=N'$target_db';" | tr -d '[:space:]')"
if [[ "$existing" != 0 ]]; then
    echo "ERROR: $target_db ya existe y no será sobrescrita." >&2
    echo "Para eliminarla usa scripts/database-drop-disposable.sh con confirmación explícita." >&2
    exit 3
fi

server_major="$("${server_sqlcmd[@]}" -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(int,SERVERPROPERTY('ProductMajorVersion'));" | tr -d '[:space:]')"
[[ "$server_major" =~ ^[0-9]+$ && "$server_major" -ge 13 ]] || {
    echo "ERROR: se requiere SQL Server 2016 (13.x) o superior." >&2
    exit 1
}

app_password_sql="${APP_DB_PASSWORD//\'/\'\'}"
"${server_sqlcmd[@]}" -Q "CREATE DATABASE [$target_db] COLLATE Modern_Spanish_CI_AS; ALTER DATABASE [$target_db] SET RECOVERY SIMPLE; ALTER DATABASE [$target_db] SET COMPATIBILITY_LEVEL=130; IF NOT EXISTS(SELECT 1 FROM sys.server_principals WHERE name=N'$APP_DB_USER') CREATE LOGIN [$APP_DB_USER] WITH PASSWORD=N'$app_password_sql',CHECK_POLICY=OFF,CHECK_EXPIRATION=OFF;" >/dev/null

apply_file(){
    local file="$1" log_file
    log_file="$(mktemp)"
    if ! "${db_sqlcmd[@]}" -i /dev/stdin < "$file" >"$log_file"; then
        echo "ERROR: SQL Server rechazó $file." >&2
        sed -n '/^Msg /,+1p;/^Sqlcmd:/p' "$log_file" >&2
        rm -f "$log_file"
        return 1
    fi
    rm -f "$log_file"
}
apply_file database/baseline/schema/001_tables.sql
apply_file database/baseline/schema/002_foreign_keys.sql
apply_file database/baseline/schema/003_indexes.sql
for file in database/baseline/functions/*.sql; do apply_file "$file"; done
for file in database/baseline/procedures/*.sql; do apply_file "$file"; done
apply_file database/baseline/schema/004_extended_properties.sql
apply_file database/seeds/001_structural.sql
"${db_sqlcmd[@]}" -v TestAdminPassword="$admin_password" TestTeacherPassword="$teacher_password" TestStudentPassword="$student_password" \
    -i /dev/stdin < database/seeds/002_fixtures.sql >/dev/null
"${db_sqlcmd[@]}" -v AppUser="$APP_DB_USER" -i /dev/stdin < database/baseline/security/001_application_permissions.sql >/dev/null
"${db_sqlcmd[@]}" -v TestAdminPassword="$admin_password" TestTeacherPassword="$teacher_password" TestStudentPassword="$student_password" \
    -i /dev/stdin < database/tests/baseline_contracts.sql >/dev/null

if [[ "$mode" == valk11 ]]; then
    apply_file database/migrations/001_valk11_certificate_authorization.sql
    apply_file database/migrations/001_valk11_certificate_authorization.sql
fi

echo "Reconstrucción $mode completada en $target_db."
