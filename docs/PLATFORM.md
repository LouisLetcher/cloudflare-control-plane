# Platform vision

This repo is the **control plane** for a personal or small-team Cloudflare edge:

```
cloudflare-control-plane (Terraform + policy)
        │
        ├── Zone / DNS / Email / Access / WAF
        ├── Shared KV namespaces
        └── workers/registry.json
                │
                ├── examples/cron-worker (Wrangler)
                └── email-router (Wrangler, optional)
```

## Commands

| Intent | Command |
|--------|---------|
| Bootstrap | `bash scripts/setup-dev.sh` |
| Preflight | `bash scripts/preflight.sh` |
| Plan | `bash scripts/plan-terraform.sh` |
| Apply | `bash scripts/apply-terraform.sh` |
| HTTP block (email-only) | Terraform `cloudflare_ruleset.block_public_http`; verified by `python3 -m tools.ensure_block_public_http` |
| Sync KV → wrangler | `bash scripts/sync-kv-wrangler.sh` |
| Deploy app worker | `bash scripts/deploy-worker.sh <name>` |
| Policy check | `python3 -m tools.policy_check` |

## Multi-environment

- Production: `terraform/terraform.tfvars`
- Staging: `terraform/environments/staging.tfvars.example` → copy to staging tfvars

## Future: self-healing

`/.github/workflows/health-check.yml` is the hook point for automated remediation PRs when drift or email routing status degrades.

## Future: Zero Trust mesh

Use Workers **service bindings** between apps for internal RPC. Do not expose cron/admin workers on public HTTP unless intentional (custom subdomain + Access).
