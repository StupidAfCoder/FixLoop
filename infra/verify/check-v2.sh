#!/usr/bin/env bash
# Proves V2 closes the Supabase REST surface without breaking the API's role.
# Simulates a stock Supabase project: anon/authenticated exist and have broad
# default grants, exactly as Supabase sets them up.
set -u
C=fixloop-v2-check
PASS=0; FAIL=0
ok()   { echo "  PASS: $*"; PASS=$((PASS+1)); }
bad()  { echo "  FAIL: $*"; FAIL=$((FAIL+1)); }

docker rm -f "$C" >/dev/null 2>&1
docker run -d --name "$C" -e POSTGRES_PASSWORD=pg -e POSTGRES_DB=fixloop postgres:16 >/dev/null || exit 1
for i in $(seq 1 60); do
  docker exec "$C" pg_isready -U postgres -d fixloop >/dev/null 2>&1 && break
  sleep 1
done

q() { docker exec -i "$C" psql -U postgres -d fixloop -tA -v ON_ERROR_STOP=1 -c "$1"; }
qfile() { docker exec -i "$C" psql -U postgres -d fixloop -q -v ON_ERROR_STOP=1 -f -; }

echo "== 1. Apply V1 (baseline schema) =="
if qfile < apps/api/src/main/resources/db/migration/V1__init.sql >/dev/null 2>&1; then
  ok "V1 applied cleanly to a fresh PostgreSQL 16"
else
  bad "V1 failed to apply"; docker rm -f "$C" >/dev/null; exit 1
fi

echo "== 2. Simulate stock Supabase exposure =="
q "CREATE ROLE anon NOLOGIN; CREATE ROLE authenticated NOLOGIN;
   GRANT USAGE ON SCHEMA public TO anon, authenticated;
   GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated;
   GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated;
   GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated;
   INSERT INTO departments (name, code, kind) VALUES ('Exposed Dept','EXPOSED','SERVICE');" >/dev/null
BEFORE=$(q "SELECT count(*) FROM information_schema.role_table_grants
             WHERE table_schema='public' AND grantee IN ('anon','authenticated');")
echo "  grants visible to anon/authenticated before V2: $BEFORE"
[ "${BEFORE:-0}" -gt 0 ] && ok "test setup really does expose tables (baseline is unsafe)" \
                          || bad "setup wrong: nothing was exposed"

echo "== 3. Confirm the leak is real before fixing it =="
# tail -1 drops psql's "SET" status line so only the count is compared.
LEAK=$(q "SET ROLE anon; SELECT count(*) FROM users;" 2>/dev/null | tail -1 || echo DENIED)
if [ "$LEAK" = "DENIED" ]; then
  bad "anon could not read users even before V2 (baseline simulation is wrong)"
else
  ok "before V2, anon CAN read public.users (password_hash included): rows=$LEAK"
fi

echo "== 4. Apply V2 =="
if qfile < apps/api/src/main/resources/db/migration/V2__lock_down_public_schema.sql 2>&1 | grep -v NOTICE | grep -q .; then
  bad "V2 produced unexpected output (review above)"
else
  ok "V2 applied with no errors"
fi

echo "== 5. After V2: no grants remain =="
AFTER=$(q "SELECT count(*) FROM information_schema.role_table_grants
            WHERE table_schema='public' AND grantee IN ('anon','authenticated');")
[ "${AFTER:-1}" = "0" ] && ok "anon/authenticated hold 0 public table grants" \
                         || bad "still $AFTER table grants reachable by anon/authenticated"

SEQ=$(q "SELECT count(*) FROM information_schema.role_usage_grants
          WHERE object_schema='public' AND grantee IN ('anon','authenticated');")
[ "${SEQ:-1}" = "0" ] && ok "no sequence/usage grants remain" || bad "$SEQ usage grants remain"

echo "== 6. RLS enabled on every public table =="
NRLS=$(q "SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
           WHERE n.nspname='public' AND c.relkind='r' AND NOT c.relrowsecurity;")
TOTAL=$(q "SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
            WHERE n.nspname='public' AND c.relkind='r';")
[ "${NRLS:-1}" = "0" ] && ok "RLS enabled on all $TOTAL public tables" || bad "$NRLS tables still lack RLS"

echo "== 7. Views are security_invoker =="
BADV=$(q "SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
           WHERE n.nspname='public' AND c.relkind='v'
             AND COALESCE((SELECT option_value FROM pg_options_to_table(c.reloptions)
                           WHERE option_name='security_invoker'),'false') <> 'true';")
[ "${BADV:-1}" = "0" ] && ok "all analytics views run as the caller" || bad "$BADV views still owner-run"

echo "== 8. anon is actually refused now =="
for t in users complaints complaint_events attachments refresh_tokens v_open_by_status; do
  OUT=$(q "SET ROLE anon; SELECT count(*) FROM $t;" 2>&1)
  if echo "$OUT" | grep -qi "permission denied"; then
    ok "anon denied on public.$t"
  else
    bad "anon CAN still read public.$t → $OUT"
  fi
done

echo "== 9. The API's own role still works (no FORCE RLS) =="
API_OK=$(q "INSERT INTO departments (name, code, kind) VALUES ('After V2','AFTERV2','SERVICE') RETURNING name;" | head -1)
[ "$API_OK" = "After V2" ] && ok "table owner can still write" || bad "owner write broke: $API_OK"
CNT=$(q "SELECT count(*) FROM complaints;")
[ "$CNT" = "0" ] && ok "owner can still read (bypasses RLS as table owner)" || bad "owner read broke"

echo
echo "RESULT: $PASS passed, $FAIL failed"
docker rm -f "$C" >/dev/null 2>&1
[ "$FAIL" = "0" ]
