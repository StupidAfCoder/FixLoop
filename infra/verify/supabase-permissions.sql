-- Read-only permission + exposure audit. Safe to run in the Supabase SQL editor.
-- Run BEFORE applying V2 (expect findings) and AFTER (expect the PASS lines).
-- This script never writes.

-- 1. Who am I, and can I do DDL?
SELECT current_user, session_user;
SELECT rolsuper, rolcreaterole, rolcreatedb, rolbypassrls
FROM pg_roles WHERE rolname = current_user;

-- 2. Does this project have Flyway history? (ADR-003 open question)
SELECT to_regclass('public.flyway_schema_history') AS flyway_history;

-- 3. Tables in public and whether RLS is on. expect_rls must be true for all.
SELECT c.relname                       AS table_name,
       c.relrowsecurity                AS rls_enabled,
       c.relforcerowsecurity           AS rls_forced,
       pg_get_userbyid(c.relowner)     AS owner
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p')
ORDER BY c.relname;

-- 4. Policies (V2 adds none on purpose; grants are revoked instead).
SELECT schemaname, tablename, policyname, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;

-- 5. The real check: can anon / authenticated reach the data?
--    Every row below must show 0 grants.
SELECT grantee,
       table_name,
       string_agg(DISTINCT privilege_type, ', ' ORDER BY privilege_type) AS privileges
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND grantee IN ('anon', 'authenticated')
GROUP BY grantee, table_name
ORDER BY grantee, table_name;

-- 6. Sequences are a second door (nextval is not a table privilege).
SELECT grantee, object_name, privilege_type
FROM information_schema.role_usage_grants
WHERE object_schema = 'public' AND grantee IN ('anon', 'authenticated');

-- 7. Analytics views: owner-run views leak aggregates. security_invoker must be on.
SELECT c.relname AS view_name,
       COALESCE((SELECT option_value FROM pg_options_to_table(c.reloptions)
                 WHERE option_name = 'security_invoker'), 'false') AS security_invoker
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relkind = 'v'
ORDER BY c.relname;

-- 8. Sanity: the JDBC role the API uses must still reach the app tables.
--    Run while connected as that role (or check ownership above).
SELECT count(*) AS departments FROM public.departments;
