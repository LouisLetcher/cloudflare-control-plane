# Workers

Worker **code** lives in app repos or `examples/`. This repo provisions **shared infra** (KV, DNS placeholders) and documents how apps connect.

## Registry

Copy `workers/registry.json.example` → `workers/registry.json` (gitignored):

```json
{
  "workers": [
    {
      "name": "cron-worker",
      "repo_path": "${CF_CONTROL_PLANE_ROOT}/examples/cron-worker",
      "subdomain": "app",
      "kv_binding": "APP_STATE"
    }
  ]
}
```

Set `CF_CONTROL_PLANE_ROOT` to this repo's path, or use an absolute `repo_path`.

Deploy:

```bash
bash scripts/deploy-worker.sh cron-worker
```

## Secure cron worker pattern

The included `examples/cron-worker` demonstrates:

| Concern | Implementation |
|---------|----------------|
| Secrets | `wrangler secret put ADMIN_SECRET` — never in git |
| Admin HTTP | Bearer token (constant-time compare) on `/admin` |
| Public HTTP | Disabled — `"workers_dev": false`, `"preview_urls": false` |
| State | KV namespace `APP_STATE` (provisioned by Terraform) |
| Cron | Schedule in `wrangler.jsonc` |
| Local config | Copy `wrangler.jsonc.example` → `wrangler.jsonc` (gitignored) |

### Wiring KV from this repo

After `terraform apply`:

```bash
bash scripts/sync-kv-wrangler.sh
```

Or read IDs manually:

```bash
terraform -chdir=terraform output -json shared_kv_namespace_ids
```

Update local `examples/cron-worker/wrangler.jsonc`:

```jsonc
"kv_namespaces": [{ "binding": "APP_STATE", "id": "<id from terraform>" }]
```

Then deploy:

```bash
bash scripts/deploy-worker.sh cron-worker
```

## Custom subdomain (optional)

If `worker_subdomains = ["app"]` in tfvars, DNS points `app.yourdomain.com` to Workers.

Add a route in the app's `wrangler.jsonc`:

```jsonc
"routes": [{ "pattern": "app.yourdomain.com/*", "zone_name": "yourdomain.com" }]
```

Workers.dev URLs are optional. For cron-only workers, keep `workers_dev: false` and use custom routes only if you expose a subdomain intentionally.

## Adding a new worker app

1. Add KV title to `shared_kv_namespaces` in tfvars (if needed)
2. Add subdomain to `worker_subdomains` (optional)
3. `terraform apply`
4. Register app in `workers/registry.json`
5. Follow the same secret + wrangler pattern as `examples/cron-worker`

## Do not double-run

One cron source per app. Worker **or** local process — not both against the same downstream.
