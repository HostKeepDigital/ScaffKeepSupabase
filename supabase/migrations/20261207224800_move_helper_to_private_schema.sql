-- Keep the RLS helper out of the public API (Supabase advisor 0029).
-- Policies reference the function by identity, so they keep working.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;
alter function public.current_account_id() set schema private;
