#!/usr/bin/env bash
set -euo pipefail
trap 'echo "ERROR: prueba SQL falló en la línea $LINENO" >&2' ERR

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"
set -a; source .env; set +a

run_id="$(openssl rand -hex 16)"
qa_db="alto_tabancura_disposable_${run_id}"
[[ "${APP_ENV:-}" == local ]] || { echo "ERROR: prueba sólo local" >&2; exit 1; }
[[ "${APP_DB_HOST:-}" == sqlserver && "$run_id" =~ ^[a-f0-9]{32}$ ]] || exit 1
[[ "$APP_DB_USER" =~ ^[A-Za-z][A-Za-z0-9_]{2,63}$ ]] || { echo "ERROR: APP_DB_USER inválido" >&2; exit 1; }
[[ "$BACKUP_FILE" =~ ^[A-Za-z0-9._-]+\.bak$ ]] || { echo "ERROR: BACKUP_FILE inválido" >&2; exit 1; }

sqlcmd=(docker compose exec -T -e "SQLCMDPASSWORD=$MSSQL_SA_PASSWORD" sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -No -b)
backup_path="/var/opt/mssql/backup/$BACKUP_FILE"
tmp_dir="$(mktemp -d)"
umask 077
mkdir -p data/inspection
manifest="data/inspection/migration-run-${run_id}.txt"
[[ ! -e "$manifest" ]] || { echo 'ERROR: colisión de manifiesto.' >&2; exit 1; }
printf 'run_id=%s\ndatabase=%s\nstate=preparing\n' "$run_id" "$qa_db" > "$manifest"
existing="$("${sqlcmd[@]}" -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name=N'$qa_db';" | tr -d '[:space:]')"
[[ "$existing" == 0 ]] || { echo 'ERROR: colisión de base; no se modificará.' >&2; exit 1; }

drop_qa(){
  printf "IF DB_ID(N'%s') IS NOT NULL BEGIN IF NOT EXISTS (SELECT 1 FROM [%s].sys.extended_properties WHERE class=0 AND name=N'AVX.Valk.TestRun' AND CONVERT(varchar(32),value)=N'%s') THROW 51000,'Marca no coincide.',1; ALTER DATABASE [%s] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [%s]; END;\nGO\n" "$qa_db" "$qa_db" "$run_id" "$qa_db" "$qa_db" | "${sqlcmd[@]}" >/dev/null
}
cleanup(){
  local status=$?
  trap - EXIT
  if drop_qa; then printf 'state=removed\n' >> "$manifest"; else echo "ERROR: revisar copia de migración en $manifest" >&2; status=1; fi
  rm -rf "$tmp_dir"
  exit "$status"
}
trap cleanup EXIT

restore_qa(){
  drop_qa
  local filelist="$tmp_dir/filelist" restore_sql="$tmp_dir/restore.sql" moves="" data_index=0 log_index=0
  printf "RESTORE VERIFYONLY FROM DISK=N'%s';\nGO\n" "$backup_path" | "${sqlcmd[@]}" >/dev/null
  printf "RESTORE FILELISTONLY FROM DISK=N'%s';\nGO\n" "$backup_path" | "${sqlcmd[@]}" -h -1 -W -s '|' > "$filelist"
  while IFS='|' read -r logical_name _ file_type _; do
    logical_name="${logical_name#"${logical_name%%[![:space:]]*}"}"; logical_name="${logical_name%"${logical_name##*[![:space:]]}"}"
    file_type="${file_type//[[:space:]]/}"
    [[ "$file_type" == D || "$file_type" == L ]] || continue
    [[ "$logical_name" =~ ^[A-Za-z0-9_.\ -]+$ ]] || { echo 'ERROR: nombre lógico no admitido.' >&2; exit 1; }
    logical_name="${logical_name//\'/\'\'}"
    if [[ "$file_type" == D ]]; then
      data_index=$((data_index+1)); extension=ndf; [[ $data_index -eq 1 ]] && extension=mdf
      target="/var/opt/mssql/data/${qa_db}_data_${data_index}.${extension}"
    else
      log_index=$((log_index+1)); target="/var/opt/mssql/data/${qa_db}_log_${log_index}.ldf"
    fi
    moves+="MOVE N'$logical_name' TO N'$target',"
  done < "$filelist"
  [[ $data_index -gt 0 && $log_index -gt 0 ]] || { echo "ERROR: respaldo sin archivos de datos/log" >&2; exit 1; }
  echo "   respaldo verificado; restaurando base QA"
  {
    printf "RESTORE DATABASE [%s] FROM DISK=N'%s' WITH %s RECOVERY,STATS=20;\nGO\n" "$qa_db" "$backup_path" "$moves"
    printf "ALTER DATABASE [%s] SET COMPATIBILITY_LEVEL=130;\nGO\nUSE [%s];\n" "$qa_db" "$qa_db"
    printf "EXEC sys.sp_addextendedproperty @name=N'AVX.Valk.TestRun', @value=N'%s';\n" "$run_id"
    printf "IF NOT EXISTS(SELECT 1 FROM sys.database_principals WHERE name=N'%s') CREATE USER [%s] FOR LOGIN [%s];\n" "$APP_DB_USER" "$APP_DB_USER" "$APP_DB_USER"
    printf "ELSE ALTER USER [%s] WITH LOGIN=[%s];\n" "$APP_DB_USER" "$APP_DB_USER"
    printf "GRANT CONNECT TO [%s]; GRANT EXECUTE TO [%s];\nGO\n" "$APP_DB_USER" "$APP_DB_USER"
  } > "$restore_sql"
  "${sqlcmd[@]}" -i /dev/stdin < "$restore_sql" >/dev/null
  echo "   restauración QA terminada"
}

scalar(){ "${sqlcmd[@]}" -d "$qa_db" -h -1 -W -Q "SET NOCOUNT ON; $1" | tr -d '\r' | sed '/^[[:space:]]*$/d' | tail -1 | xargs; }
install(){ "${sqlcmd[@]}" -d "$qa_db" -i /dev/stdin < database/migrations/001_valk11_certificate_authorization.sql >/dev/null; }

echo "== instalación limpia, datos históricos y reejecución =="
restore_qa
before="$(scalar "SELECT CONCAT((SELECT COUNT(*) FROM dbo.Usuario),'|',(SELECT COUNT(*) FROM dbo.UsuarioVacuna),'|',(SELECT COUNT(*) FROM dbo.Certificado));")"
install
install
after="$(scalar "SELECT CONCAT((SELECT COUNT(*) FROM dbo.Usuario),'|',(SELECT COUNT(*) FROM dbo.UsuarioVacuna),'|',(SELECT COUNT(*) FROM dbo.Certificado));")"
[[ "$before" == "$after" ]] || { echo "ERROR: la instalación alteró datos históricos" >&2; exit 1; }
"${sqlcmd[@]}" -d "$qa_db" -v AppUser="$APP_DB_USER" -i /dev/stdin < database/tests/001_valk11_certificate_authorization_regression.sql >/dev/null
[[ "$(scalar "SELECT CONVERT(varchar(64),value) FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Valk11.CertificateAuthorization.SchemaVersion';")" == 1.1.0-certificate-authorization.1 ]] || exit 1
echo "ok - instalación, reejecución, historia, cinco procedimientos, permisos e integridad"

echo "== fallo provocado y recuperación posterior =="
restore_qa
"${sqlcmd[@]}" -d "$qa_db" -Q "CREATE TRIGGER qa_FailValkChild ON DATABASE FOR CREATE_TABLE AS BEGIN SET NOCOUNT ON; IF EVENTDATA().value('(/EVENT_INSTANCE/ObjectName)[1]','sysname')=N'ValkCertificateDocumentUser' THROW 51990,'Fallo QA provocado después de iniciar la instalación.',1; END;" >/dev/null
if install 2>/dev/null; then
  echo "ERROR: el fallo QA provocado no interrumpió la instalación" >&2; exit 1
fi
[[ "$(scalar "SELECT COUNT(*) FROM sys.extended_properties WHERE class=0 AND name=N'AVX.Valk11.CertificateAuthorization.SchemaVersion';")" == 0 ]] || exit 1
"${sqlcmd[@]}" -d "$qa_db" -Q "DROP TRIGGER qa_FailValkChild ON DATABASE;" >/dev/null
install
[[ "$(scalar "SELECT COUNT(*) FROM sys.tables WHERE name IN(N'ValkCertificateDocument',N'ValkCertificateDocumentUser');")" == 2 ]] || exit 1
echo "ok - el fallo detiene la instalación sin marcador y el mismo paquete recupera"

echo "== recuperación de una instalación interrumpida =="
restore_qa
"${sqlcmd[@]}" -d "$qa_db" -Q "CREATE TABLE dbo.ValkCertificateDocument(IdDocument bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_ValkCertificateDocument PRIMARY KEY,PublicId varchar(64) NOT NULL,PhysicalName varchar(200) NOT NULL,DownloadName varchar(200) NOT NULL,DocumentType varchar(20) NOT NULL,IdActor int NOT NULL,Status varchar(10) NOT NULL,CreatedAt datetime2(0) NOT NULL CONSTRAINT DF_ValkCertificateDocument_CreatedAt DEFAULT SYSUTCDATETIME(),CompletedAt datetime2(0) NULL,CONSTRAINT UQ_ValkCertificateDocument_PublicId UNIQUE(PublicId),CONSTRAINT UQ_ValkCertificateDocument_PhysicalName UNIQUE(PhysicalName),CONSTRAINT CK_ValkCertificateDocument_PublicId CHECK(LEN(PublicId)=32 AND PublicId COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9a-f]%'),CONSTRAINT CK_ValkCertificateDocument_Type CHECK(DocumentType IN('individual','multiple','table')),CONSTRAINT CK_ValkCertificateDocument_Status CHECK(Status IN('Pending','Ready','Failed')),CONSTRAINT FK_ValkCertificateDocument_Actor FOREIGN KEY(IdActor) REFERENCES dbo.Usuario(IdUsuario));" >/dev/null
install
[[ "$(scalar "SELECT COUNT(*) FROM sys.tables WHERE name IN(N'ValkCertificateDocument',N'ValkCertificateDocumentUser');")" == 2 ]] || exit 1
[[ "$(scalar "SELECT COUNT(*) FROM sys.procedures WHERE name LIKE N'spValk11[_]%';")" == 5 ]] || exit 1
echo "ok - el mismo paquete recupera el fallo parcial esperado"

echo "Resultado migración SQL: 3 escenarios aprobados."
