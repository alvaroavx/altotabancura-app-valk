#!/usr/bin/env bash
# Ejecuta todas las suites del laboratorio en orden. Uso:
#   APP_BASE_URL=http://127.0.0.1:18081/ ./tests/all.sh            # HTTP + bundles
#   APP_BASE_URL=http://127.0.0.1:18081/ ./tests/all.sh --browser  # además, Playwright
set -uo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

database_override="${APP_DB_NAME:-}"; base_url_override="${APP_BASE_URL:-}"
set -a; source .env; set +a
[[ -z "$database_override" ]] || APP_DB_NAME="$database_override"
[[ -z "$base_url_override" ]] || APP_BASE_URL="$base_url_override"
source tests/lib/require-disposable.sh
valk_require_disposable || exit 1

# Las suites comparten la base del laboratorio: no se pueden correr dos a la vez.
exec 9>tests/.lock
flock -n 9 || { echo "Otra ejecución de pruebas está en curso (tests/.lock)." >&2; exit 1; }

suites=(bundles.sh run.sh state-a-smoke.sh certificate-authorization.sh security-contracts.sh dispatcher-admin-denials.sh
        certificate-concurrency.sh certificate-download.sh admin-vaccines.sh admin-crud.sh sql-migration.sh)
failed=()
for suite in "${suites[@]}"; do
    echo "=== $suite"
    ./tests/"$suite" || failed+=("$suite")
done

if [[ "${1:-}" == "--browser" ]]; then
    echo "=== navegador (Playwright)"
    (cd tests/browser && { [[ -d node_modules ]] || PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm ci --no-audit --no-fund; } && npx playwright test) \
        || failed+=("browser")
fi

echo
if (( ${#failed[@]} )); then echo "FALLARON: ${failed[*]}"; exit 1; fi
echo "Todas las suites aprobadas."
