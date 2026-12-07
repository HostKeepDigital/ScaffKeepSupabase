# ScaffKeep (Supabase)

Compliance tracking for UK scaffolding contractors. This repo is the move off Base44 onto Supabase.
The Base44 version stays in `scaffcheck` as a fallback until February 2027.

## Environments
- **Staging:** Supabase project `scaffkeep-staging` (London, eu-west-2)
- **Live:** created before launch

## Rules
- Changes go through a branch and CI; nothing reaches live without approval.
- Every business row carries `account_id`; row level security keeps firms apart.
- Billing fields, firm creation and upload links are server-only.
- Never commit secrets (`.env`, service role keys, Stripe keys).

## Layout
- `supabase/migrations/` - database schema, applied in filename order
