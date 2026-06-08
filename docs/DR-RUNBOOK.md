# Disaster recovery

## Token compromise

1. Revoke token in Cloudflare dashboard immediately.
2. Rotate `CLOUDFLARE_API_TOKEN` in `.env.cloudflare` and GitHub secrets.
3. Audit Workers secrets: `npx wrangler secret list` per app.

## Terraform state loss

1. Do **not** blind `apply` on production zone.
2. Restore R2 state object from backup bucket versioning.
3. If no backup: use `cf-terraforming generate` + `scripts/import-existing.sh`.
4. Reconcile KV with `import_kv_namespace_ids` in tfvars.

## Email routing misconfigured

1. Dashboard → Email → Routing → check status.
2. Verify destination inbox still verified.
3. `terraform plan` — fix MX conflicts with prior provider.

## Worker outage

1. `curl https://<worker>.workers.dev/health`
2. `npx wrangler tail` in app repo.
3. Redeploy: `bash scripts/deploy-worker.sh <name>`

## Zone lockdown (incident)

1. Set Cloudflare zone to Under Attack mode (dashboard).
2. Disable catch-all: `enable_catch_all = false` + apply.
3. Revoke Access sessions: Zero Trust → Access → Revoke.

## Recovery order

1. Restore state / imports
2. `bash scripts/preflight.sh`
3. `bash scripts/plan-terraform.sh`
4. Review plan manually
5. `bash scripts/apply-terraform.sh`
6. `bash scripts/sync-kv-wrangler.sh`
7. Redeploy workers
