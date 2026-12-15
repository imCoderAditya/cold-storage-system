#!/usr/bin/env bash
# Two sessions compete for the same rack and then the same stock. Exactly one must win each time.
set -euo pipefail
: "${DATABASE_URL:?}"
q() { psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -qtA "$@"; }
# reuse the fixtures of the integrity tests, committed this time
sed -n '/^-- fixtures/,/^CREATE FUNCTION pg_temp.move/p' "$(dirname "$0")/integrity_tests.sql" | sed '$d' | q
mv() { echo "INSERT INTO stock_movement(lot_id,location_id,movement_type,bags,weight_kg,source_type,source_id,created_by)
 VALUES ('90000000-0000-0000-0000-000000000001','62000000-0000-0000-0000-000000000001','$1',$2,$2*50,'test',gen_random_uuid(),'20000000-0000-0000-0000-000000000001')"; }
race() {  # label type bags expected_balance
  q -c "BEGIN; $(mv "$2" "$3"); SELECT pg_sleep(1.5); COMMIT" >/dev/null 2>&1 & first=$!
  sleep 0.4
  if q -c "$(mv "$2" "$3")" >/dev/null 2>&1; then second=ok; else second=rejected; fi
  wait $first
  got="$(q -c 'SELECT sum(bags) FROM stock_balance')"
  [[ $second == rejected && $got == "$4" ]] || { echo "FAIL $1: second=$second balance=$got"; exit 1; }
  echo "PASS $1"
}
race "concurrent inward cannot overfill a rack" inward 60 60
race "concurrent outward cannot oversell stock" outward -40 20
