#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"
target_db="${1:-}"
confirmation="${2:-}"
if [[ ! "$target_db" =~ ^alto_tabancura_disposable_[A-Za-z0-9_]+$ || "$confirmation" != "--confirm-drop=$target_db" ]]; then
    echo "Uso: $0 alto_tabancura_disposable_<nombre> --confirm-drop=alto_tabancura_disposable_<nombre>" >&2
    exit 2
fi
set -a; source .env; set +a
[[ "${APP_ENV:-}" == local ]] || { echo "ERROR: eliminación sólo local." >&2; exit 1; }
printf "IF DB_ID(N'%s') IS NOT NULL BEGIN ALTER DATABASE [%s] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [%s]; END;\nGO\n" \
    "$target_db" "$target_db" "$target_db" \
    | docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver \
        /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b >/dev/null
echo "Base desechable eliminada: $target_db"
