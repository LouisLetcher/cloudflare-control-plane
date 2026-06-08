# Example cron worker

Reference Worker for the control-plane boilerplate:

- Scheduled heartbeat writes to KV (`APP_STATE`)
- `GET /health` — last run timestamp (no auth; keep `workers_dev: false`)
- `POST /admin` — bearer `ADMIN_SECRET` triggers a manual KV write

## Setup

```bash
# From repo root, after terraform apply + sync-kv-wrangler.sh
cp wrangler.jsonc.example wrangler.jsonc
wrangler secret put ADMIN_SECRET
bash scripts/deploy-worker.sh
```

Or from the control-plane root:

```bash
bash scripts/deploy-worker.sh cron-worker
```

## Secrets

| Name | Purpose |
|------|---------|
| `ADMIN_SECRET` | Bearer token for `/admin` |

Never commit secrets or `wrangler.jsonc` with real KV IDs.
