#!/usr/bin/env bash
# Verifica que los bundles JS publicados en src/cache coincidan con sus fuentes
# y que la portada los pida con parámetro de versión (cache-busting).
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"

base_url_override="${APP_BASE_URL:-}"
set -a
source .env
set +a
[[ -z "$base_url_override" ]] || APP_BASE_URL="$base_url_override"
base_url="${APP_BASE_URL%/}"

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
count=0
fail() { echo "not ok - $1" >&2; exit 1; }
pass() { count=$((count + 1)); printf 'ok %02d - %s\n' "$count" "$1"; }

php scripts/build-bundles.php "$tmp_dir" >/dev/null
for bundle in jx1.0.js ja1.0.js jv1.0.js; do
    cmp -s "$tmp_dir/$bundle" "src/cache/$bundle" \
        || fail "src/cache/$bundle no coincide con sus fuentes: ejecutar php scripts/build-bundles.php"
    pass "src/cache/$bundle coincide con sus fuentes"
done

for bundle in jx1.0.js jv1.0.js; do
    node --check "src/cache/$bundle" >/dev/null 2>&1 || fail "src/cache/$bundle no es JavaScript válido"
    pass "src/cache/$bundle es JavaScript válido"
done

minor="$(sed -n "s/.*MinorVersion = '\([0-9.]*\)'.*/\1/p" src/valk/mu/v1.0/Scripts.php)"
grep -Fq "k/jv1.0.js?v=$minor\"" src/cache/jv1.0.php \
    || fail "cache/jv1.0.php no usa ?v=$minor (MinorVersion de Scripts.php)"
pass "cache/jv1.0.php usa la misma versión que Scripts.php ($minor)"

curl --silent --show-error --fail --output "$tmp_dir/home.html" "$base_url/"
grep -Eq 'src="k/jx1\.0\.js\?v=[0-9]{9,}"' "$tmp_dir/home.html" || fail "La portada no versiona jx1.0.js"
pass "La portada pide jx1.0.js con versión por fecha"
grep -Fq "src=\"k/jv1.0.js?v=$minor\"" "$tmp_dir/home.html" || fail "La portada no pide jv1.0.js?v=$minor"
pass "La portada pide jv1.0.js?v=$minor"

for bundle in jx1.0.js jv1.0.js; do
    curl --silent --show-error --fail --output "$tmp_dir/served-$bundle" "$base_url/k/$bundle"
    cmp -s "$tmp_dir/served-$bundle" "src/cache/$bundle" || fail "El servidor entrega un $bundle distinto al del repositorio"
    pass "El servidor entrega el $bundle del repositorio"
done

echo
echo "Resultado bundles: $count comprobaciones aprobadas."
