-- V2: close the Supabase REST surface.
--
-- WHY THIS EXISTS
-- V1__init.sql creates the application schema with no RLS and no grants, which
-- is correct for a server-side JDBC client but NOT for a Supabase project.
-- Supabase publishes every table in the `public` schema over PostgREST and its
-- default privileges let the `anon` and `authenticated` roles read them. On a
-- stock project that means anyone holding the (public, shipped-in-client) anon
-- JWT can run:
--
--   GET /rest/v1/users?select=email,password_hash,role
--   GET /rest/v1/complaints?select=*
--
-- i.e. dump every bcrypt hash and every complaint, including sensitive ones.
-- The API's own JWT + role checks are irrelevant to that path because PostgREST
-- never reaches the API.
--
-- WHAT THIS DOES
--   1. enables RLS on every table in `public` (deny by default);
--   2. revokes all table/sequence/function privileges from anon + authenticated;
--   3. makes the analytics views security_invoker so they cannot be read through
--      the view owner's privileges;
--   4. revokes the DEFAULT privileges that Supabase grants to anon/authenticated
--      for objects created later in `public`, so a future migration cannot
--      silently re-open the hole that this file just closed.
--
-- WHY STEP 4 MATTERS (do not drop it)
-- Enabling RLS on today's tables is not enough. `pg_default_acl` on a stock
-- project contains
--   postgres  r  public  {postgres=arwdDxtm,anon=arwdDxtm,authenticated=arwdDxtm,...}
-- so every CREATE TABLE by `postgres` hands anon full privileges again. Without
-- step 4 the lockdown decays the first time anyone adds a table.
--
-- WHAT THIS DELIBERATELY DOES NOT DO
--   * no FORCE ROW LEVEL SECURITY: the `postgres` role used by the JDBC pool
--     owns these tables and must keep full access. Forcing RLS would break the
--     API. Access control for the API remains its own JWT + role checks.
--   * no policies are added: with all grants revoked, no client role can reach
--     the tables at all. Add least-privilege policies only if you later adopt a
--     real Supabase client — do not do both halves at once.
--   * schema USAGE is left alone. It grants nothing on its own and keeps
--     PostgREST errors honest ("permission denied for table") instead of
--     "schema not found".
--
-- VERIFY AFTER APPLYING (all four must hold):
--   SELECT c.relname, c.relacl::text FROM pg_class c
--     JOIN pg_namespace n ON n.oid=c.relnamespace
--    WHERE n.nspname='public' AND c.relacl::text ~ '(anon|authenticated)';   -- 0 rows
--   SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
--    WHERE n.nspname='public' AND c.relkind='r' AND NOT c.relrowsecurity;    -- 0
--   SELECT viewname FROM pg_views v JOIN pg_class c ON c.relname=v.viewname
--    WHERE v.schemaname='public' AND (c.reloptions IS NULL
--          OR NOT ('security_invoker=true' = ANY(c.reloptions)));            -- 0 rows
--   SELECT defaclacl::text FROM pg_default_acl
--    WHERE defaclnamespace='public'::regnamespace
--      AND defaclacl::text ~ '(anon|authenticated)';                          -- 0 rows
--
-- FORWARD-ONLY. Never edit V1. Applied deliberately (ADR-003), not by startup.

DO $$
DECLARE
  has_anon          boolean := EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon');
  has_authenticated boolean := EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated');
  target_role       text;
  owner_role        text;
  tbl               record;
  seq               record;
  fn                record;
BEGIN
  IF NOT has_anon AND NOT has_authenticated THEN
    RAISE NOTICE 'V2: no anon/authenticated roles (plain PostgreSQL); nothing to revoke.';
    RETURN;
  END IF;

  FOREACH target_role IN ARRAY (
    SELECT array_agg(rolname) FROM pg_roles
    WHERE rolname IN ('anon', 'authenticated')
  )
  LOOP
    -- Tables: deny by default, then remove every grant.
    FOR tbl IN
      SELECT tablename FROM pg_tables WHERE schemaname = 'public'
    LOOP
      EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', tbl.tablename);
      EXECUTE format('REVOKE ALL ON TABLE public.%I FROM %I', tbl.tablename, target_role);
    END LOOP;

    FOR seq IN
      SELECT sequencename FROM pg_sequences WHERE schemaname = 'public'
    LOOP
      EXECUTE format('REVOKE ALL ON SEQUENCE public.%I FROM %I', seq.sequencename, target_role);
    END LOOP;

    FOR fn IN
      SELECT p.oid::regprocedure AS signature
      FROM pg_proc p
      JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public'
    LOOP
      EXECUTE format('REVOKE ALL ON FUNCTION %s FROM %I', fn.signature, target_role);
    END LOOP;
  END LOOP;

  -- Views are not covered by pg_tables. security_invoker makes a view run with
  -- the caller's privileges, so an owner-run view can never become a bypass of
  -- the RLS applied above. Without this, anon can still read v_open_by_status,
  -- v_open_by_department and v_created_per_day even with every base-table grant
  -- revoked, because views execute as their owner (`postgres`, which bypasses
  -- RLS).
  FOR tbl IN
    SELECT viewname AS tablename FROM pg_views WHERE schemaname = 'public'
  LOOP
    EXECUTE format('ALTER VIEW public.%I SET (security_invoker = true)', tbl.tablename);
    FOREACH target_role IN ARRAY (
      SELECT array_agg(rolname) FROM pg_roles
      WHERE rolname IN ('anon', 'authenticated')
    )
    LOOP
      EXECUTE format('REVOKE ALL ON TABLE public.%I FROM %I', tbl.tablename, target_role);
    END LOOP;
  END LOOP;

  -- Stop the hole from reopening for future objects. Only roles we can actually
  -- act for are touched: ALTER DEFAULT PRIVILEGES FOR ROLE x requires membership
  -- in x, and a plain local PostgreSQL has no supabase_admin.
  FOREACH target_role IN ARRAY (
    SELECT array_agg(rolname) FROM pg_roles
    WHERE rolname IN ('anon', 'authenticated')
  )
  LOOP
    FOREACH owner_role IN ARRAY ARRAY['postgres', 'supabase_admin']
    LOOP
      IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = owner_role)
         AND pg_has_role(current_user, owner_role::name, 'MEMBER') THEN
        EXECUTE format(
          'ALTER DEFAULT PRIVILEGES FOR ROLE %I IN SCHEMA public REVOKE ALL ON TABLES FROM %I',
          owner_role, target_role);
        EXECUTE format(
          'ALTER DEFAULT PRIVILEGES FOR ROLE %I IN SCHEMA public REVOKE ALL ON SEQUENCES FROM %I',
          owner_role, target_role);
        EXECUTE format(
          'ALTER DEFAULT PRIVILEGES FOR ROLE %I IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM %I',
          owner_role, target_role);
      ELSE
        RAISE NOTICE 'V2: skipping default privileges for role % (not a member or absent)', owner_role;
      END IF;
    END LOOP;
  END LOOP;
END
$$;
