# Security Policy

## Scope

Infrastructure-as-code for Cloudflare zones. No application secrets belong in git.

## Secrets matrix

| Secret | Where it lives | Commit? |
|--------|----------------|---------|
| `CLOUDFLARE_API_TOKEN` | `.env.cloudflare` / `TF_VAR_cloudflare_api_token` | Never |
| `terraform.tfvars` | Local only (from `.example`) | Never |
| Worker app secrets (`ADMIN_SECRET`, webhooks, etc.) | App repos (Worker secrets / `.env`) | Never |
| KV namespace IDs | Terraform output → local `wrangler.jsonc` in app repos | Never |
| `workers/registry.json` | Local paths to app repos | Never (may leak machine layout) |

Committed templates: `.env.example`, `.env.cloudflare.example`, `terraform/terraform.tfvars.example`, `workers/registry.json.example`.

## API token hygiene

- Use scoped tokens, not Global API Key.
- Rotate after any accidental exposure.
- Separate tokens for CI (plan-only vs apply) if you add GitHub Actions apply later.

## Email routing

- Verify the destination inbox in Cloudflare before applying rules.
- Keep `enable_catch_all = false` unless you accept spam volume (dashboard catch-all DROP is valid for email-only zones).
- With `manage_dmarc_dns = false`, existing `_dmarc` records are preserved; only enable Terraform DMARC management when you intend to replace them.

## Workers

- Authenticate admin routes with bearer tokens (see `examples/cron-worker` `ADMIN_SECRET` pattern).
- Do not run duplicate crons (Worker + local process) against the same downstream.
- Cron and admin secrets stay in Worker secrets, not `vars` in wrangler.

## Reporting

Open a private security advisory on GitHub or contact the maintainers directly. Do not paste tokens or tfvars in public issues.
