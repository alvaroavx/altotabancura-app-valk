#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"
source_db="${1:-}"
if [[ ! "$source_db" =~ ^alto_tabancura_disposable_[A-Za-z0-9_]+$ ]]; then
    echo "Uso: $0 alto_tabancura_disposable_<nombre>" >&2
    exit 2
fi

set -a; source .env; set +a
[[ "${APP_ENV:-}" == local ]] || { echo "ERROR: inventario sólo local." >&2; exit 1; }
sqlcmd=(docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver \
    /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b -d "$source_db" -h -1 -W -w 65535 -s $'\t')
output_dir="database/baseline/manifest"
mkdir -p "$output_dir"

query(){
    local output="$1" header="$2" sql="$3"
    printf '%s\n' "$header" > "$output_dir/$output"
    "${sqlcmd[@]}" -Q "SET NOCOUNT ON; $sql" < /dev/null | tr -d '\r' | sed '/^[[:space:]]*$/d' >> "$output_dir/$output"
}

query database.tsv $'compatibility_level\tcollation\trecovery_model\tread_committed_snapshot\tsnapshot_isolation' \
    "SELECT compatibility_level,collation_name,recovery_model_desc,is_read_committed_snapshot_on,snapshot_isolation_state_desc FROM sys.databases WHERE database_id=DB_ID();"

query objects.tsv $'schema\tname\ttype\ttype_desc\tencrypted\tdefinition_sha256' \
    "SELECT s.name,o.name,o.type,o.type_desc,ISNULL(OBJECTPROPERTY(o.object_id,'IsEncrypted'),0),ISNULL(CONVERT(varchar(66),HASHBYTES('SHA2_256',CONVERT(varbinary(max),RTRIM(REPLACE(REPLACE(m.definition,CHAR(13),''),CHAR(10),' ')))),1),'') FROM sys.objects o JOIN sys.schemas s ON s.schema_id=o.schema_id LEFT JOIN sys.sql_modules m ON m.object_id=o.object_id WHERE o.is_ms_shipped=0 ORDER BY o.type_desc,s.name,o.name;"

query columns.tsv $'schema\ttable\tordinal\tcolumn\ttype\tmax_length\tprecision\tscale\tnullable\tidentity\tseed\tincrement\tdefault_name\tdefault_definition\tcollation' \
    "SELECT s.name,t.name,c.column_id,c.name,ty.name,c.max_length,c.precision,c.scale,c.is_nullable,c.is_identity,ISNULL(CONVERT(varchar(30),ic.seed_value),''),ISNULL(CONVERT(varchar(30),ic.increment_value),''),ISNULL(dc.name,''),ISNULL(dc.definition,''),ISNULL(c.collation_name,'') FROM sys.tables t JOIN sys.schemas s ON s.schema_id=t.schema_id JOIN sys.columns c ON c.object_id=t.object_id JOIN sys.types ty ON ty.user_type_id=c.user_type_id LEFT JOIN sys.identity_columns ic ON ic.object_id=c.object_id AND ic.column_id=c.column_id LEFT JOIN sys.default_constraints dc ON dc.parent_object_id=c.object_id AND dc.parent_column_id=c.column_id ORDER BY s.name,t.name,c.column_id;"

query keys.tsv $'type\tconstraint\tschema\ttable\tindex_type\tordinal\tcolumn\tdescending' \
    "SELECT kc.type,kc.name,OBJECT_SCHEMA_NAME(kc.parent_object_id),OBJECT_NAME(kc.parent_object_id),i.type_desc,ic.key_ordinal,c.name,ic.is_descending_key FROM sys.key_constraints kc JOIN sys.indexes i ON i.object_id=kc.parent_object_id AND i.index_id=kc.unique_index_id JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id ORDER BY 3,4,2,ic.key_ordinal;"

query foreign_keys.tsv $'constraint\tparent_schema\tparent_table\tordinal\tparent_column\treferenced_schema\treferenced_table\treferenced_column\tupdate_action\tdelete_action\ttrusted\tenabled' \
    "SELECT fk.name,OBJECT_SCHEMA_NAME(fk.parent_object_id),OBJECT_NAME(fk.parent_object_id),fkc.constraint_column_id,pc.name,OBJECT_SCHEMA_NAME(fk.referenced_object_id),OBJECT_NAME(fk.referenced_object_id),rc.name,fk.update_referential_action_desc,fk.delete_referential_action_desc,1-fk.is_not_trusted,1-fk.is_disabled FROM sys.foreign_keys fk JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id=fk.object_id JOIN sys.columns pc ON pc.object_id=fkc.parent_object_id AND pc.column_id=fkc.parent_column_id JOIN sys.columns rc ON rc.object_id=fkc.referenced_object_id AND rc.column_id=fkc.referenced_column_id ORDER BY 2,3,1,fkc.constraint_column_id;"

query indexes.tsv $'schema\ttable\tindex\ttype\tunique\tordinal\tkey_ordinal\tincluded\tdescending\tcolumn\tfilter' \
    "SELECT OBJECT_SCHEMA_NAME(i.object_id),OBJECT_NAME(i.object_id),i.name,i.type_desc,i.is_unique,ic.index_column_id,ic.key_ordinal,ic.is_included_column,ic.is_descending_key,c.name,ISNULL(i.filter_definition,'') FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE t.is_ms_shipped=0 AND i.name IS NOT NULL AND i.is_hypothetical=0 ORDER BY 1,2,3,ic.index_column_id;"

query parameters.tsv $'schema\tmodule\tparameter_id\tname\ttype\tmax_length\tprecision\tscale\toutput' \
    "SELECT OBJECT_SCHEMA_NAME(p.object_id),OBJECT_NAME(p.object_id),p.parameter_id,p.name,TYPE_NAME(p.user_type_id),p.max_length,p.precision,p.scale,p.is_output FROM sys.parameters p JOIN sys.objects o ON o.object_id=p.object_id WHERE o.is_ms_shipped=0 ORDER BY 1,2,p.parameter_id;"

query dependencies.tsv $'referencing_schema\treferencing_object\treferencing_type\treferenced_schema\treferenced_object\treferenced_entity\tambiguous' \
    "SELECT OBJECT_SCHEMA_NAME(d.referencing_id),OBJECT_NAME(d.referencing_id),o.type,ISNULL(d.referenced_schema_name,''),ISNULL(d.referenced_entity_name,''),ISNULL(CONVERT(varchar(20),d.referenced_id),''),d.is_ambiguous FROM sys.sql_expression_dependencies d JOIN sys.objects o ON o.object_id=d.referencing_id WHERE o.is_ms_shipped=0 ORDER BY 1,2,4,5;"

echo "Inventario escrito en $output_dir."
