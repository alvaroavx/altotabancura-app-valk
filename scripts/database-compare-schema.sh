#!/usr/bin/env bash
set -Eeuo pipefail
trap 'status=$?; echo "ERROR: fallo técnico durante la comparación (línea ${BASH_LINENO[0]}, código $status)." >&2; exit "$status"' ERR

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"
source_db="${1:-}"
target_db="${2:-}"
for db in "$source_db" "$target_db"; do
    [[ "$db" =~ ^alto_tabancura_disposable_[A-Za-z0-9_]+$ ]] || { echo "ERROR: ambas bases deben estar marcadas como desechables." >&2; exit 2; }
done
set -a; source .env; set +a
[[ "${APP_ENV:-}" == local ]] || { echo "ERROR: comparación sólo local." >&2; exit 1; }

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

snapshot(){
    local db="$1" output="$2"
    local raw_output="${output}.raw"
    if ! docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver \
        /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b -d "$db" -h -1 -W -w 65535 -Q "
SET NOCOUNT ON;
SELECT CONCAT('DB|',compatibility_level,'|',collation_name COLLATE DATABASE_DEFAULT,'|',recovery_model_desc COLLATE DATABASE_DEFAULT,'|',is_read_committed_snapshot_on,'|',snapshot_isolation_state_desc COLLATE DATABASE_DEFAULT,'|',is_auto_close_on,'|',is_auto_shrink_on,'|',page_verify_option_desc COLLATE DATABASE_DEFAULT) FROM sys.databases WHERE database_id=DB_ID();
SELECT CONCAT('OBJ|',s.name COLLATE DATABASE_DEFAULT,'|',o.name COLLATE DATABASE_DEFAULT,'|',o.type COLLATE DATABASE_DEFAULT,'|',ISNULL(m.uses_ansi_nulls,0),'|',ISNULL(m.uses_quoted_identifier,0),'|',ISNULL(CONVERT(varchar(66),HASHBYTES('SHA2_256',CONVERT(varbinary(max),RTRIM(REPLACE(REPLACE(m.definition,CHAR(13),''),CHAR(10),' ')))),1),'') COLLATE DATABASE_DEFAULT) FROM sys.objects o JOIN sys.schemas s ON s.schema_id=o.schema_id LEFT JOIN sys.sql_modules m ON m.object_id=o.object_id WHERE o.is_ms_shipped=0 ORDER BY s.name,o.name,o.type;
SELECT CONCAT('COL|',OBJECT_SCHEMA_NAME(c.object_id) COLLATE DATABASE_DEFAULT,'|',OBJECT_NAME(c.object_id) COLLATE DATABASE_DEFAULT,'|',c.column_id,'|',c.name COLLATE DATABASE_DEFAULT,'|',TYPE_NAME(c.user_type_id) COLLATE DATABASE_DEFAULT,'|',c.max_length,'|',c.precision,'|',c.scale,'|',c.is_nullable,'|',c.is_identity,'|',ISNULL(CONVERT(varchar(30),ic.seed_value),'') COLLATE DATABASE_DEFAULT,'|',ISNULL(CONVERT(varchar(30),ic.increment_value),'') COLLATE DATABASE_DEFAULT,'|',ISNULL(dc.name,'') COLLATE DATABASE_DEFAULT,'|',ISNULL(dc.definition,'') COLLATE DATABASE_DEFAULT,'|',ISNULL(c.collation_name,'') COLLATE DATABASE_DEFAULT) FROM sys.columns c JOIN sys.tables t ON t.object_id=c.object_id LEFT JOIN sys.identity_columns ic ON ic.object_id=c.object_id AND ic.column_id=c.column_id LEFT JOIN sys.default_constraints dc ON dc.parent_object_id=c.object_id AND dc.parent_column_id=c.column_id WHERE t.is_ms_shipped=0 ORDER BY OBJECT_SCHEMA_NAME(c.object_id),OBJECT_NAME(c.object_id),c.column_id;
SELECT CONCAT('KEY|',kc.type COLLATE DATABASE_DEFAULT,'|',kc.name COLLATE DATABASE_DEFAULT,'|',OBJECT_SCHEMA_NAME(kc.parent_object_id) COLLATE DATABASE_DEFAULT,'|',OBJECT_NAME(kc.parent_object_id) COLLATE DATABASE_DEFAULT,'|',i.type_desc COLLATE DATABASE_DEFAULT,'|',ic.key_ordinal,'|',c.name COLLATE DATABASE_DEFAULT,'|',ic.is_descending_key) FROM sys.key_constraints kc JOIN sys.indexes i ON i.object_id=kc.parent_object_id AND i.index_id=kc.unique_index_id JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id ORDER BY OBJECT_SCHEMA_NAME(kc.parent_object_id),OBJECT_NAME(kc.parent_object_id),kc.name,ic.key_ordinal;
SELECT CONCAT('FK|',fk.name COLLATE DATABASE_DEFAULT,'|',OBJECT_SCHEMA_NAME(fk.parent_object_id) COLLATE DATABASE_DEFAULT,'|',OBJECT_NAME(fk.parent_object_id) COLLATE DATABASE_DEFAULT,'|',fkc.constraint_column_id,'|',pc.name COLLATE DATABASE_DEFAULT,'|',OBJECT_SCHEMA_NAME(fk.referenced_object_id) COLLATE DATABASE_DEFAULT,'|',OBJECT_NAME(fk.referenced_object_id) COLLATE DATABASE_DEFAULT,'|',rc.name COLLATE DATABASE_DEFAULT,'|',fk.update_referential_action_desc COLLATE DATABASE_DEFAULT,'|',fk.delete_referential_action_desc COLLATE DATABASE_DEFAULT,'|',fk.is_not_trusted,'|',fk.is_disabled) FROM sys.foreign_keys fk JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id=fk.object_id JOIN sys.columns pc ON pc.object_id=fkc.parent_object_id AND pc.column_id=fkc.parent_column_id JOIN sys.columns rc ON rc.object_id=fkc.referenced_object_id AND rc.column_id=fkc.referenced_column_id ORDER BY OBJECT_SCHEMA_NAME(fk.parent_object_id),OBJECT_NAME(fk.parent_object_id),fk.name,fkc.constraint_column_id;
SELECT CONCAT('IDX|',OBJECT_SCHEMA_NAME(i.object_id) COLLATE DATABASE_DEFAULT,'|',OBJECT_NAME(i.object_id) COLLATE DATABASE_DEFAULT,'|',i.name COLLATE DATABASE_DEFAULT,'|',i.type_desc COLLATE DATABASE_DEFAULT,'|',i.is_unique,'|',i.is_disabled,'|',i.has_filter,'|',ISNULL(i.filter_definition,'') COLLATE DATABASE_DEFAULT,'|',i.fill_factor,'|',i.is_padded,'|',i.ignore_dup_key,'|',i.allow_row_locks,'|',i.allow_page_locks,'|',ic.index_column_id,'|',ic.key_ordinal,'|',ic.is_included_column,'|',ic.is_descending_key,'|',c.name COLLATE DATABASE_DEFAULT) FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE t.is_ms_shipped=0 AND i.name IS NOT NULL AND i.is_hypothetical=0 ORDER BY OBJECT_SCHEMA_NAME(i.object_id),OBJECT_NAME(i.object_id),i.name,ic.index_column_id;
SELECT CONCAT('PAR|',OBJECT_SCHEMA_NAME(p.object_id) COLLATE DATABASE_DEFAULT,'|',OBJECT_NAME(p.object_id) COLLATE DATABASE_DEFAULT,'|',p.parameter_id,'|',p.name COLLATE DATABASE_DEFAULT,'|',TYPE_NAME(p.user_type_id) COLLATE DATABASE_DEFAULT,'|',p.max_length,'|',p.precision,'|',p.scale,'|',p.is_output) FROM sys.parameters p JOIN sys.objects o ON o.object_id=p.object_id WHERE o.is_ms_shipped=0 ORDER BY OBJECT_SCHEMA_NAME(p.object_id),OBJECT_NAME(p.object_id),p.parameter_id;
SELECT CONCAT('DEP|',OBJECT_SCHEMA_NAME(d.referencing_id) COLLATE DATABASE_DEFAULT,'|',OBJECT_NAME(d.referencing_id) COLLATE DATABASE_DEFAULT,'|',ISNULL(d.referenced_schema_name,'') COLLATE DATABASE_DEFAULT,'|',ISNULL(d.referenced_entity_name,'') COLLATE DATABASE_DEFAULT,'|',ISNULL(COL_NAME(d.referenced_id,d.referenced_minor_id),'') COLLATE DATABASE_DEFAULT,'|',d.is_ambiguous) FROM sys.sql_expression_dependencies d JOIN sys.objects o ON o.object_id=d.referencing_id WHERE o.is_ms_shipped=0 ORDER BY OBJECT_SCHEMA_NAME(d.referencing_id),OBJECT_NAME(d.referencing_id),d.referenced_schema_name,d.referenced_entity_name,COL_NAME(d.referenced_id,d.referenced_minor_id);
SELECT CONCAT('EP|',ep.class_desc COLLATE DATABASE_DEFAULT,'|',ISNULL(OBJECT_SCHEMA_NAME(ep.major_id),'') COLLATE DATABASE_DEFAULT,'|',ISNULL(OBJECT_NAME(ep.major_id),'') COLLATE DATABASE_DEFAULT,'|',ep.minor_id,'|',ep.name COLLATE DATABASE_DEFAULT,'|',CONVERT(nvarchar(4000),ep.value) COLLATE DATABASE_DEFAULT) FROM sys.extended_properties ep WHERE ep.class<>0 ORDER BY ep.class,OBJECT_SCHEMA_NAME(ep.major_id),OBJECT_NAME(ep.major_id),ep.minor_id,ep.name;
" < /dev/null > "$raw_output"; then
        echo "ERROR: SQL Server rechazó la instantánea de metadatos de $db." >&2
        sed -n '/^Msg /,+1p;/^Sqlcmd:/p' "$raw_output" >&2
        return 1
    fi
    tr -d '\r' < "$raw_output" | sed '/^[[:space:]]*$/d' > "$output"
}

snapshot "$source_db" "$tmp_dir/source.txt"
snapshot "$target_db" "$tmp_dir/target.txt"
if ! diff -u "$tmp_dir/source.txt" "$tmp_dir/target.txt" > "$tmp_dir/diff.txt"; then
    echo "ERROR: la reconstrucción no es estructuralmente equivalente." >&2
    sed -n '1,240p' "$tmp_dir/diff.txt" >&2
    exit 1
fi
echo "Esquemas equivalentes: $source_db == $target_db"
