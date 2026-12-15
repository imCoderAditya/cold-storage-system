#!/usr/bin/env bash
# Development migration runner: applies pending SQL files once, in order, and rejects edited files.
# Usage: DATABASE_URL=postgresql://... ./migrate.sh
# Recovery: each file runs in one transaction, so a failed migration leaves no partial change.
set -euo pipefail
: "${DATABASE_URL:?set DATABASE_URL}"
dir="$(cd "$(dirname "$0")/../migrations" && pwd)"
q() { psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -qtA "$@"; }
q -c "SET client_min_messages = warning; CREATE TABLE IF NOT EXISTS schema_migration (version text PRIMARY KEY, sha256 text NOT NULL, applied_at timestamptz NOT NULL DEFAULT now())"
for f in "$dir"/*.sql; do
  v="$(basename "$f" .sql)"; sum="$(sha256sum "$f" | cut -d' ' -f1)"
  old="$(q -c "SELECT sha256 FROM schema_migration WHERE version = '$v'")"
  if [[ -n "$old" ]]; then
    [[ "$old" == "$sum" ]] || { echo "ERROR: applied migration $v was modified" >&2; exit 1; }
    continue
  fi
  q --single-transaction -f "$f" -c "INSERT INTO schema_migration (version, sha256) VALUES ('$v', '$sum')"
  echo "applied $v"
done
