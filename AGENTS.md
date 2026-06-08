# Agent guide — cloudflare-control-plane

Cloudflare **control plane** boilerplate: Terraform for zone/email/security/KV; Wrangler deploys stay in app repos or `examples/`.

## Scope boundaries

| Own here | Do not own here |
|----------|-----------------|
| Zone settings, DNS (when toggled on), Email Routing rules, WAF/headers (when enabled), shared KV namespaces, Access apps | Worker business logic, cron schedules (beyond examples), app secrets, per-app `wrangler.jsonc` deploys |
| `workers/email-router/` (optional inbound email worker) | Production app repos (register paths in `workers/registry.json`) |
| `examples/cron-worker/` (reference cron + KV pattern) | |

**Rule:** Terraform provisions shared infra; apps consume outputs (KV IDs, subdomains) via `scripts/sync-kv-wrangler.sh`.

## Secrets — never commit

Gitignored only:

- `.env.cloudflare` — `CLOUDFLARE_API_TOKEN`
- `.env` — account/zone/destination (non-secret IDs, but local)
- `terraform/terraform.tfvars` — full stack config
- `terraform/imports.tf` — zone-specific import IDs
- `terraform/backend.hcl`, `terraform/override.tf` — local backend overrides
- `workers/registry.json` — absolute paths to app repos on your machine

Templates in git: `*.example`, `terraform.tfvars.example`, `registry.json.example`.

Do not paste tokens, tfvars, or registry paths into commits, PRs, or issues.

## Standard workflow

```bash
bash scripts/setup-dev.sh          # once: venv, pre-commit, terraform init
# edit .env, .env.cloudflare, terraform/terraform.tfvars, workers/registry.json

bash scripts/preflight.sh          # token + tfvars + registry
bash scripts/plan-terraform.sh     # plan only; review before apply
bash scripts/apply-terraform.sh    # interactive confirm; runs ensure_block_public_http after apply
bash scripts/sync-kv-wrangler.sh   # push KV IDs into app wrangler configs
bash scripts/deploy-worker.sh cron-worker
```

Use `.venv/bin/python3` or activate `.venv` before Python tools if `opentelemetry` import fails.

Policy guardrails: `python3 -m tools.policy_check terraform/terraform.tfvars`

Standalone HTTP block (when not applying Terraform): `python3 -m tools.ensure_block_public_http`

## Adopting a live zone (critical)

If your zone **already exists** in Cloudflare, use safe defaults in `terraform/terraform.tfvars.example`:

| Toggle | Default | Why |
|--------|---------|-----|
| `manage_apex_dns` | `false` | Avoid overwriting existing apex web DNS |
| `manage_www_dns` | `false` | www may differ from template |
| `manage_dmarc_dns` | `false` | Existing `_dmarc` may be stricter than template |
| `manage_mta_sts_dns` | `false` | Only enable when MTA-STS is intentional |
| `manage_email_destination_address` | `false` | Destination inbox may already be verified |
| `block_public_http` | `true` | WAF custom ruleset blocks all HTTP/HTTPS at edge |
| `manage_security_rulesets` | `false` | Optional extra WAF/headers — separate from block-all |
| `enable_catch_all` | `false` | Catch-all forwards spam; DROP in dashboard is valid |
| `enable_access` | `false` | Zero Trust needs plan + token permissions |

Before first apply on an existing zone:

1. Audit via Cloudflare API (DNS, email rules, SSL mode, KV, workers).
2. Copy `terraform/imports.tf.example` → `terraform/imports.tf` and import existing Email Routing settings + rules.
3. Set `import_kv_namespace_ids` for Wrangler-created KV (e.g. `APP_STATE`).
4. Run `terraform plan` and confirm **no apex/DMARC/catch-all destruction**.

## Terraform notes

- Provider: `cloudflare/cloudflare ~> 5.19` — v5 resource shapes (`cloudflare_zone_setting`, `cloudflare_zero_trust_access_*`, ruleset `rules = [...]` lists).
- Do **not** use removed/invalid settings (e.g. `zero_rtt` rejected on Free plan).
- Remote state: S3/R2 via `terraform/backend.hcl` (from example). Local dev may use gitignored `terraform/override.tf` with `backend "local"`.
- `cloudflare_workers_kv_namespace` is skipped for titles listed in `import_kv_namespace_ids`; IDs surface in output `shared_kv_namespace_ids`.

## Linked apps

`workers/registry.json` (local) maps worker names to repo paths. Included example:

- **cron-worker** — reference cron + KV pattern in `examples/cron-worker/`

After Terraform apply, always run KV sync before deploying workers.

**Public access:** Cron-only workers must set `"workers_dev": false` and `"preview_urls": false` in `wrangler.jsonc` so admin routes are not exposed on `*.workers.dev`.

## CI

Workflows expect GitHub secrets for plan-only: `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_ZONE_NAME`, `EMAIL_DESTINATION`. No apply in CI unless you add it explicitly.

Validate locally: `pre-commit run --all-files`, `pytest`, `terraform -chdir=terraform validate`.

## Public access lockdown (email-only zone)

When the zone is **email-only** (no public website):

1. Remove tunnel/apex web DNS (no A/AAAA/CNAME at `@` or `www`).
2. Set `block_public_http = true` in tfvars (token **Account WAF → Edit** + Zone **Firewall Services → Edit**).
3. Cron workers: `"workers_dev": false` and `"preview_urls": false` in `wrangler.jsonc`, then redeploy.

Terraform manages the zone's `http_request_firewall_custom` ruleset. `tools/ensure_block_public_http.py` verifies the block-all rule after apply.

- Minimize diff; match existing script/tool patterns in `tools/` and `scripts/`.
- Do not enable `manage_apex_dns`, `manage_dmarc_dns`, or `enable_catch_all` without explicit operator approval.
- Do not run `terraform apply` without a reviewed plan on production zones.
- Worker admin routes: bearer/cron secrets in Worker secrets, never in Terraform or git.

## Docs map

- Setup: `docs/SETUP.md`
- Email: `docs/EMAIL-ROUTING.md`
- Workers: `docs/WORKERS.md`
- Token scopes: `config/api-token-template.md`
- Security: `SECURITY.md`
- DR: `docs/DR-RUNBOOK.md`
