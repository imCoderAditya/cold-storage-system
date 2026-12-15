#!/usr/bin/env bash
# Creates a throwaway PostgreSQL cluster, migrates it and runs the integrity and concurrency tests.
# Run as a non-root user. PGBIN may point to the PostgreSQL bin directory.
set -euo pipefail
export PATH="${PGBIN:-/usr/lib/postgresql/16/bin}:$PATH"
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'pg_ctl -D "$tmp/data" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$tmp"' EXIT
initdb -D "$tmp/data" -A trust -U postgres >/dev/null
pg_ctl -D "$tmp/data" -o "-k $tmp -c listen_addresses=''" -l "$tmp/log" -w start >/dev/null
createdb -h "$tmp" -U postgres cs_test
export DATABASE_URL="postgresql://postgres@/cs_test?host=$tmp"

"$root/scripts/migrate.sh"
"$root/scripts/migrate.sh"   # second run must be a no-op
psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$root/tests/integrity_tests.sql" 2>&1 | sed -n 's/.*NOTICE:  //p;/ERROR/p'
"$root/tests/concurrency_test.sh"
for i in 1 2; do psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -f "$root/seeds/0001_permissions_roles.sql"; done
echo "PASS seed is repeatable"
if [[ -n "${DOCS_DIR:-}" ]]; then python3 "$root/scripts/generate_schema_docs.py"; fi
echo "ALL DATABASE TESTS PASSED"
