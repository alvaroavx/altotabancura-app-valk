#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"

source_db="${1:-}"
if [[ ! "$source_db" =~ ^alto_tabancura_disposable_[A-Za-z0-9_]+$ ]]; then
    echo "Uso: $0 alto_tabancura_disposable_<nombre>" >&2
    echo "La extracción sólo acepta una base local marcada explícitamente como desechable." >&2
    exit 2
fi
if [[ ! -f .env ]]; then
    echo "ERROR: falta .env." >&2
    exit 1
fi

set -a; source .env; set +a
[[ "${APP_ENV:-}" == local ]] || { echo "ERROR: extracción sólo local." >&2; exit 1; }

sqlcmd=(docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver \
    /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b -d "$source_db")

exists="$("${sqlcmd[@]}" -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name=DB_NAME();" | tr -d '[:space:]')"
[[ "$exists" == 1 ]] || { echo "ERROR: no existe $source_db." >&2; exit 1; }

valk_objects="$("${sqlcmd[@]}" -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.objects WHERE name LIKE N'ValkCertificate%' OR name LIKE N'spValk11[_]%';" | tr -d '[:space:]')"
[[ "$valk_objects" == 0 ]] || { echo "ERROR: la fuente contiene objetos Valk 1.1; no es una línea base original." >&2; exit 1; }

mkdir -p database/baseline/functions database/baseline/procedures database/baseline/manifest
rm -f database/baseline/functions/*.sql database/baseline/procedures/*.sql

module_list="$(mktemp)"
trap 'rm -f "$module_list"' EXIT
"${sqlcmd[@]}" -h -1 -W -w 65535 -s '|' -Q "SET NOCOUNT ON; SELECT s.name,o.name,o.type,m.uses_ansi_nulls,m.uses_quoted_identifier,CONVERT(varchar(66),HASHBYTES('SHA2_256',CONVERT(varbinary(max),RTRIM(REPLACE(REPLACE(m.definition,CHAR(13),''),CHAR(10),' ')))),1) FROM sys.objects o JOIN sys.schemas s ON s.schema_id=o.schema_id JOIN sys.sql_modules m ON m.object_id=o.object_id WHERE o.is_ms_shipped=0 AND o.type IN('P','FN','IF','TF') ORDER BY o.type,s.name,o.name;" \
    | tr -d '\r' | sed '/^[[:space:]]*$/d' > "$module_list"

printf 'schema\tname\ttype\tansi_nulls\tquoted_identifier\tdefinition_sha256\n' > database/baseline/manifest/modules.tsv

while IFS='|' read -r schema name type ansi quoted definition_hash; do
    schema="$(printf '%s' "$schema" | xargs)"
    name="$(printf '%s' "$name" | xargs)"
    type="$(printf '%s' "$type" | xargs)"
    ansi="$(printf '%s' "$ansi" | xargs)"
    quoted="$(printf '%s' "$quoted" | xargs)"
    definition_hash="$(printf '%s' "$definition_hash" | xargs)"
    [[ -n "$schema" && -n "$name" ]] || continue

    case "$type" in
        P) output="database/baseline/procedures/${schema}.${name}.sql" ;;
        FN|IF|TF) output="database/baseline/functions/${schema}.${name}.sql" ;;
        *) echo "ERROR: tipo de módulo inesperado: $type" >&2; exit 1 ;;
    esac

    {
        [[ "$ansi" == 1 ]] && echo 'SET ANSI_NULLS ON;' || echo 'SET ANSI_NULLS OFF;'
        echo 'GO'
        [[ "$quoted" == 1 ]] && echo 'SET QUOTED_IDENTIFIER ON;' || echo 'SET QUOTED_IDENTIFIER OFF;'
        echo 'GO'
        "${sqlcmd[@]}" -y 0 -Q "SET NOCOUNT ON; SELECT definition FROM sys.sql_modules WHERE object_id=OBJECT_ID(N'[$schema].[$name]');" < /dev/null | tr -d '\r'
        echo 'GO'
    } > "$output"

    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$schema" "$name" "$type" "$ansi" "$quoted" "$definition_hash" \
        >> database/baseline/manifest/modules.tsv
done < "$module_list"

echo "Módulos extraídos: $(($(wc -l < database/baseline/manifest/modules.tsv)-1))"
