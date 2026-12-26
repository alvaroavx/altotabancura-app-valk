#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
run_id="$(openssl rand -hex 16)"
raw="/tmp/valk-coverage-${run_id}"
report="$(pwd)/data/inspection/coverage-${run_id}"
export VALK_TEST_RUN_ID="$run_id" APP_DB_NAME="alto_tabancura_disposable_${run_id}"
export VALK_TEST_WEB_CONTAINER="valk-test-web-${run_id}" VALK_COVERAGE=1 VALK_COVERAGE_DIR="$raw"
export VALK_TEST_PORT="${VALK_TEST_PORT:-18082}"
export APP_BASE_URL="http://127.0.0.1:${VALK_TEST_PORT}/"
export VALK_JS_COVERAGE_DIR="$raw/js"
export VALK_PLAYWRIGHT_OUTPUT="$raw/playwright"
umask 077
mkdir -m 711 "$raw"
mkdir -m 733 "$raw/php" "$raw/js"
created=0
cleanup() {
  local status=$?
  trap - EXIT
  if (( created )); then
    if ! ./scripts/remove-test-copy.sh "$run_id" "--confirm=$run_id"; then
      echo "ERROR: recuperación manual necesaria; manifiesto data/inspection/test-run-${run_id}.txt" >&2
      status=1
    fi
  elif [[ -e "data/inspection/test-run-${run_id}.txt" ]]; then
    if ! ./scripts/recover-test-copy.sh "$run_id" "--confirm=$run_id"; then
      echo "ERROR: creación interrumpida; revisar manifiesto data/inspection/test-run-${run_id}.txt" >&2
    fi
    status=1
  fi
  rm -rf "$raw"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
if ! docker image inspect alto-tabancura-coverage-local:latest >/dev/null 2>&1; then
  docker image inspect alto-tabancura-local-web:latest >/dev/null 2>&1 || docker compose build web
  docker build -f tests/coverage/Dockerfile -t alto-tabancura-coverage-local .
fi
./scripts/create-test-copy.sh
created=1
if ! ./tests/all.sh --browser 2>&1 | awk '/^=== / || /^Resultado[ :]/ || /^Estado A:/ || /^[[:space:]]*[0-9]+ passed / || /^Todas las suites aprobadas\./ { print; fflush(); }'; then
  echo 'ERROR: falló la suite; revisar el escenario en una copia desechable sin registrar datos clínicos.' >&2
  exit 1
fi
./tests/coverage/read-concurrency.sh
./tests/coverage/write-benchmark.sh
./tests/coverage/sql-comparison.sh
python3 tests/coverage/report.py "$raw" "$report"
[[ -n "$(find "$raw/php" -name '*.json' -print -quit)" ]] || { echo 'ERROR: PCOV no capturó peticiones HTTP.' >&2; exit 1; }
[[ -n "$(find "$raw/js" -name '*.json' -print -quit)" ]] || { echo 'ERROR: V8 no capturó pruebas de navegador.' >&2; exit 1; }
