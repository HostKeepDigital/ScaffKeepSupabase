# ScaffKeep release pipeline

Status: **planned (backlog)**. Agreed 8 December 2026. Build in the order of the backlog items at the end.

## Goal

Every change reaches customers through the same route, with tests and a written sign-off at each step.
Approved changes can wait in `pre-live` and be released to live at any time, including out of hours,
then checked against a demo firm in live that is never charged.

## The route

```
feature/* ──PR + CI──► main ──auto deploy──► TEST
                                              │  tested in test
                                              ▼
                     PR: main → pre-live   (leads only, written sign-off required)
                                              │  waits here, ready to release
                                              ▼
                     PR: pre-live → live   (owners only)
                                              │  merge = deploy
                                              ▼
                     LIVE → automatic @smoke scenarios as "ScaffKeep Demo Ltd"
                          → manual check as the demo firm
```

| Stage | What it is | Runs where |
| --- | --- | --- |
| `feature/*`, `fix/*`, `chore/*`, `test/*`, `docs/*` | Work in progress, one purpose per branch | PR checks only |
| `main` | Merged, CI-green code | Deploys automatically to **test** |
| `pre-live` | Code signed off in test, waiting for release | No deployment; a holding branch |
| `live` | What customers run | Deploys to **live** on merge |

## Environments

| | Test | Live |
| --- | --- | --- |
| Supabase | `scaffkeep-test` (renamed from `scaffkeep-staging`), test organisation, free plan | `scaffkeep-live`, **separate** live organisation, Pro plan from launch |
| Website | `test.scaffkeep.co.uk` (Cloudflare Pages) | `app.scaffkeep.co.uk` (Cloudflare Pages) |
| Marketing / holding page | – | `scaffkeep.co.uk` |
| Data | Made-up test data only | Real customers + "ScaffKeep Demo Ltd" |
| Stripe | Test mode | Live mode |

## Roles and permissions

| | Developer | Lead | Owner |
| --- | --- | --- | --- |
| Work on branches, open PRs | ✓ | ✓ | ✓ |
| Use test (site and database) | ✓ | ✓ | ✓ |
| Approve and merge into `pre-live` | ✗ | ✓ | ✓ |
| Merge `pre-live` → `live` (release) | ✗ | ✗ | ✓ |
| Live database, live keys, live Stripe | ✗ | ✗ | ✓ |

**Now:** one person (Tyler) holds every role. Branch rules still apply to keep the habit.

**When staff join:**
- The repo moves to a GitHub organisation ("Keepsuite") on the Team plan.
- GitHub teams `developers`, `leads`, `owners`. Granting or removing a role = adding or removing a person from a team. GitHub logs each change.
- Staff are invited to the Supabase **test** organisation only. The live organisation stays owner-only.

### How the lock-out is enforced (not just agreed)

1. **Branch protection:** only `leads` + `owners` can merge into `pre-live`; only `owners` into `live`. Direct pushes are blocked on both.
2. **Approval:** a PR into `pre-live` needs approval from a lead who did not open it (or the owner).
3. **Live keys are scoped to the `live` branch** via a GitHub environment, so a job running from any other branch cannot read them.
4. **Live Supabase sits in its own organisation**, which only owners belong to.

## Pre-live sign-off

Every PR into `pre-live` uses this template, and an automatic check blocks the merge until every heading has a real answer (empty or "N/A"-only answers fail):

```markdown
## Pre-live sign-off
**What changed:**
**Why:**
**How it was tested (in test):**
**Risks / anything to watch after release:**
**Signed off by:**
```

The completed PR is the permanent record of who signed what off, and why.

## Releasing to live

1. Open (or use the waiting) PR `pre-live` → `live`.
2. Merge it, at any time, including out of hours.
3. The pipeline then:
   - applies database changes (`supabase/migrations`) to live,
   - deploys the **same build** that was tested (not a rebuild),
   - tags the release (e.g. `release-2027-01-09-1`),
   - runs the `@smoke` scenarios as "ScaffKeep Demo Ltd".
4. You run your manual check logged in as the demo firm.
5. If anything is wrong: run **Roll back live**, which redeploys the previous release tag.

### Rules that keep rollback safe

- Database changes must be backwards-compatible: add first, remove in a later release ("expand, then contract").
- No release changes the database in a way the previous release cannot run against.

## Demo firm in live: "ScaffKeep Demo Ltd"

- Permanent firm in the live database, flagged **billing-exempt**. The database refuses to link it to Stripe; a test proves it.
- Made-up operatives only. All its emails go to an address the owner controls, never a real person.
- Excluded from customer counts and reporting.
- Used by the `@smoke` scenarios after every release, and for manual checks.

## Tests at each stage

| Stage | Tests | Blocking? |
| --- | --- | --- |
| PR into `main` | Unit tests, lint, build, Gherkin integration (local database) | Yes |
| Push to `main` | As above, plus `@quarantine` report | Quarantine: no |
| Deploy to test | Gherkin `@smoke` against test | Yes |
| PR into `pre-live` | Sign-off template check, lead approval | Yes |
| Release to live | Gherkin `@smoke` against live as the demo firm | Yes; failure triggers a rollback prompt |

Tags: `@pending` = agreed, not built (never run). `@quarantine` = built, known to fail, reason noted (reported on `main`, never blocks). `@smoke` = short checks safe to run against a deployed environment.

## Costs (estimates, confirm before upgrading)

| Item | When | Monthly |
| --- | --- | --- |
| Supabase test organisation | Now | £0 |
| Supabase live organisation, Pro | From launch | $25 |
| Cloudflare Pages | Now | £0 |
| GitHub Team (organisation) | When staff join | per person; confirm current price |

## Backlog (build in this order)

Each item is its own branch and PR.

1. **Rename staging to test; create the live Supabase organisation and project.**
2. **Cloudflare Pages:** test site, live site, holding page on `scaffkeep.co.uk`; move DNS without breaking email.
3. **Branches:** create `pre-live` and `live`; protect both (no direct pushes, PRs only).
4. **Deploy workflows:** `main` → test (migrations + site); `live` → live with branch-scoped keys; release tagging; **Roll back live**.
5. **Pre-live sign-off:** PR template + blocking check that every heading is answered.
6. **Demo firm:** billing-exempt flag enforced in the database, seed "ScaffKeep Demo Ltd", `@smoke` scenarios.
7. **Dry run:** one small change through test → pre-live → live, then a rollback.
8. **When staff join:** GitHub organisation + Team plan, `developers` / `leads` / `owners` teams, restrict `pre-live` to leads and `live` to owners.
