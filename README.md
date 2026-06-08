# Cloudflare control plane

Terraform-managed Cloudflare stack for personal domains: email routing, safe adoption of live zones, WAF lockdown, shared Worker KV, optional Zero Trust Access, and policy-as-code guardrails.

Worker **application code** stays in separate repos or in `examples/`; this repo owns shared infrastructure and the deploy/sync toolchain.

## Features

- Zone settings, DNS toggles (apex/www/MTA-STS/DMARC), Email Routing rules
- WAF custom ruleset to block all public HTTP/HTTPS (`block_public_http`)
- Shared KV namespaces with import/adopt for existing Wrangler-created KV
- Optional Cloudflare Access (email OTP) on worker subdomains
- Python tools: preflight, KV→wrangler sync, policy checks, post-apply WAF verify
- CI: pre-commit, pytest, Checkov, terraform plan on PRs, nightly drift detection
- Optional inbound email worker (`workers/email-router/`)
- Example cron worker (`examples/cron-worker/`)

## Quick start

```bash
git clone https://github.com/YOUR_ORG/cloudflare-control-plane.git
cd cloudflare-control-plane
bash scripts/setup-dev.sh
# Edit: .env, .env.cloudflare, terraform/terraform.tfvars, workers/registry.json

bash scripts/preflight.sh
bash scripts/plan-terraform.sh
bash scripts/apply-terraform.sh   # also runs ensure_block_public_http when enabled
bash scripts/sync-kv-wrangler.sh
bash scripts/deploy-worker.sh cron-worker
```

For an **email-only zone** (no public website): keep `manage_apex_dns = false`, set `block_public_http = true`, and deploy cron workers with `"workers_dev": false` and `"preview_urls": false`.

## Architecture

- **Terraform** — zone, email, security, DNS, Access, shared KV
- **Python tools** — preflight, KV sync, policy checks, WAF verify
- **Wrangler** — worker scripts in app repos + `examples/` + optional `workers/email-router`

## Docs

- [AGENTS.md](AGENTS.md) — operator/agent guide (adopt toggles, lockdown, workflow)
- [docs/SETUP.md](docs/SETUP.md)
- [docs/EMAIL-ROUTING.md](docs/EMAIL-ROUTING.md)
- [docs/WORKERS.md](docs/WORKERS.md)
- [docs/PLATFORM.md](docs/PLATFORM.md)
- [docs/OBSERVABILITY.md](docs/OBSERVABILITY.md)
- [docs/DR-RUNBOOK.md](docs/DR-RUNBOOK.md)
- [SECURITY.md](SECURITY.md)
- [config/api-token-template.md](config/api-token-template.md)

## GitHub secrets (optional, for PR plans)

`CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_ZONE_NAME`, `EMAIL_DESTINATION`

## Support

If this project helps you, you can [buy me a coffee](https://buymeacoffee.com/jwrcbp9pbvc).

## License

MIT — see [LICENSE](LICENSE).
