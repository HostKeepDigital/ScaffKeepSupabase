-- ScaffKeep initial schema (ported from Base44 entities).
-- Principles:
--   * Every business row belongs to one account; RLS keeps firms apart.
--   * Billing/subscription fields are written by the server only (Stripe webhook).
--   * Upload tokens are stored hashed, never in plain text.
--   * Files live in a private bucket, path = <account_id>/<operative_id>/<file>.
--   * Archive/retention columns exist from day one for UK GDPR.

-- ---------- helpers ----------
create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end $$;

-- ---------- accounts (one per firm) ----------
create table public.accounts (
  id                      uuid primary key default gen_random_uuid(),
  company_name            text not null check (length(company_name) between 1 and 200),
  description             text check (length(description) <= 1000),
  owner_user_id           uuid not null references auth.users(id) on delete restrict,
  subscription_status     text not null default 'trial_active'
                            check (subscription_status in ('trial_active','active','lapsed')),
  trial_ends_at           timestamptz,
  has_used_trial          boolean not null default false,
  current_period_end      timestamptz,
  stripe_customer_id      text unique,
  stripe_subscription_id  text unique,
  plan                    text check (plan in ('crew','contractor','firm')),
  billing                 text not null default 'monthly' check (billing in ('monthly','annual')),
  pending_plan            text check (pending_plan in ('crew','contractor','firm')),
  pending_billing         text check (pending_billing in ('monthly','annual')),
  cancel_at_period_end    boolean not null default false,
  cancel_at               timestamptz,
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now()
);
create index accounts_owner_user_id_idx on public.accounts(owner_user_id);
create trigger accounts_updated_at before update on public.accounts
  for each row execute function public.set_updated_at();

-- ---------- profiles (links a login to its firm) ----------
create table public.profiles (
  user_id     uuid primary key references auth.users(id) on delete cascade,
  account_id  uuid references public.accounts(id) on delete set null,
  role        text not null default 'user' check (role in ('admin','user')),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index profiles_account_id_idx on public.profiles(account_id);
create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();

-- The firm of the signed-in user. SECURITY DEFINER so RLS policies can call it
-- without recursing into profiles' own policies.
create or replace function public.current_account_id()
returns uuid language sql stable security definer set search_path = '' as $$
  select account_id from public.profiles where user_id = auth.uid()
$$;
revoke all on function public.current_account_id() from public, anon;
grant execute on function public.current_account_id() to authenticated;

-- ---------- operatives ----------
create table public.operatives (
  id            uuid primary key default gen_random_uuid(),
  account_id    uuid not null references public.accounts(id) on delete cascade,
  full_name     text not null check (length(full_name) between 1 and 200),
  company_name  text,
  email         text,
  phone         text,
  role          text not null default 'Scaffolder',
  notes         text check (length(notes) <= 2000),
  archived_at   timestamptz,          -- set when the operative leaves the firm
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
create index operatives_account_id_idx on public.operatives(account_id);
create trigger operatives_updated_at before update on public.operatives
  for each row execute function public.set_updated_at();

-- ---------- compliance documents ----------
create table public.compliance_documents (
  id                   uuid primary key default gen_random_uuid(),
  account_id           uuid not null references public.accounts(id) on delete cascade,
  operative_id         uuid not null references public.operatives(id) on delete cascade,
  document_type        text not null check (document_type in
                         ('CISRS Card','Public Liability Insurance','Employers Liability Insurance','RAMS')),
  description          text check (length(description) <= 1000),
  storage_path         text,          -- object path in the private 'compliance-documents' bucket
  issue_date           date,
  expiry_date          date,
  issue_date_source    text check (issue_date_source in ('ai','manual')),
  expiry_date_source   text check (expiry_date_source in ('ai','manual')),
  verdict_outcome      text check (verdict_outcome in ('clean','warn')),
  verdict_message      text check (length(verdict_message) <= 500),
  override_confirmed   boolean not null default false,
  -- Card verification record (e.g. checked in CSCS Smart Check). UI comes after launch.
  verified_at          timestamptz,
  verified_by          uuid references auth.users(id) on delete set null,
  uploaded_at          timestamptz not null default now(),
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);
create index compliance_documents_account_id_idx on public.compliance_documents(account_id);
create index compliance_documents_operative_id_idx on public.compliance_documents(operative_id);
create index compliance_documents_expiry_idx on public.compliance_documents(expiry_date);
create index compliance_documents_verified_by_idx on public.compliance_documents(verified_by);
create trigger compliance_documents_updated_at before update on public.compliance_documents
  for each row execute function public.set_updated_at();

-- A document must belong to an operative in the same firm.
create or replace function public.check_document_account()
returns trigger language plpgsql set search_path = '' as $$
begin
  if not exists (select 1 from public.operatives o
                 where o.id = new.operative_id and o.account_id = new.account_id) then
    raise exception 'operative does not belong to this account';
  end if;
  return new;
end $$;
create trigger compliance_documents_same_account before insert or update on public.compliance_documents
  for each row execute function public.check_document_account();

-- ---------- upload invites (operative magic links) ----------
create table public.upload_invites (
  id            uuid primary key default gen_random_uuid(),
  account_id    uuid not null references public.accounts(id) on delete cascade,
  operative_id  uuid not null references public.operatives(id) on delete cascade,
  token_hash    text not null unique,  -- sha256 of the token; the token itself is never stored
  description   text check (length(description) <= 1000),
  expires_at    timestamptz not null default now() + interval '30 days',
  is_active     boolean not null default true,
  created_at    timestamptz not null default now()
);
create index upload_invites_account_id_idx on public.upload_invites(account_id);
create index upload_invites_operative_id_idx on public.upload_invites(operative_id);

-- ---------- operative count (derived, never trusted from the client) ----------
create or replace view public.account_operative_counts
with (security_invoker = true) as
  select account_id, count(*)::int as operative_count
  from public.operatives
  where archived_at is null
  group by account_id;

-- ---------- row level security ----------
alter table public.accounts             enable row level security;
alter table public.profiles             enable row level security;
alter table public.operatives           enable row level security;
alter table public.compliance_documents enable row level security;
alter table public.upload_invites       enable row level security;

-- accounts: members read their firm; only name/description are editable by users.
-- Creation, billing fields and deletion are server-only (service role bypasses RLS).
create policy accounts_select on public.accounts for select to authenticated
  using (id = (select public.current_account_id()));
create policy accounts_update on public.accounts for update to authenticated
  using (id = (select public.current_account_id()))
  with check (id = (select public.current_account_id()));
revoke all on public.accounts from anon, authenticated;
grant select on public.accounts to authenticated;
grant update (company_name, description) on public.accounts to authenticated;

-- profiles: a user reads only their own; account_id/role are server-set only.
create policy profiles_select on public.profiles for select to authenticated
  using (user_id = (select auth.uid()));
revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;

-- operatives, documents, invites: full access within your own firm only.
create policy operatives_all on public.operatives for all to authenticated
  using (account_id = (select public.current_account_id()))
  with check (account_id = (select public.current_account_id()));

create policy compliance_documents_all on public.compliance_documents for all to authenticated
  using (account_id = (select public.current_account_id()))
  with check (account_id = (select public.current_account_id()));

-- Invites: firm can list/revoke its invites; creating one (and the token) is server-only.
create policy upload_invites_select on public.upload_invites for select to authenticated
  using (account_id = (select public.current_account_id()));
create policy upload_invites_update on public.upload_invites for update to authenticated
  using (account_id = (select public.current_account_id()))
  with check (account_id = (select public.current_account_id()));
revoke all on public.upload_invites from anon, authenticated;
grant select on public.upload_invites to authenticated;
grant update (is_active) on public.upload_invites to authenticated;

revoke all on public.operatives, public.compliance_documents from anon;
revoke all on public.account_operative_counts from anon;

-- ---------- private file storage ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('compliance-documents', 'compliance-documents', false, 10485760,
        array['image/jpeg','image/png','image/webp','image/heic','application/pdf']);

-- Signed-in users may read/delete only files under their own firm's folder.
-- Operative uploads go through a server function (token check), not direct upload.
create policy compliance_files_select on storage.objects for select to authenticated
  using (bucket_id = 'compliance-documents'
         and (storage.foldername(name))[1] = (select public.current_account_id())::text);
create policy compliance_files_delete on storage.objects for delete to authenticated
  using (bucket_id = 'compliance-documents'
         and (storage.foldername(name))[1] = (select public.current_account_id())::text);
