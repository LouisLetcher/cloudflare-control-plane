# Setup

## Prerequisites

- Cloudflare account with your domain on **Full** DNS setup
- [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.6
- `pre-commit` (installed by `scripts/setup-dev.sh`)
- Destination inbox for email forwarding (Gmail, Fastmail, etc.)

## 1. Bootstrap

```bash
git clone https://github.com/YOUR_ORG/cloudflare-control-plane.git
cd cloudflare-control-plane
bash scripts/setup-dev.sh
```

Set the repo root for registry paths (add to your shell profile or `.env`):

```bash
export CF_CONTROL_PLANE_ROOT="$PWD"
```

## 2. Configure

Edit gitignored files:

**`.env`**

```bash
CLOUDFLARE_ACCOUNT_ID=...
CLOUDFLARE_ZONE_NAME=yourdomain.com
EMAIL_DESTINATION=you@gmail.com
```

**`.env.cloudflare`** — scoped API token ([config/api-token-template.md](../config/api-token-template.md))

**`terraform/terraform.tfvars`** — copy from `terraform.tfvars.example`, set addresses and toggles (see [AGENTS.md](../AGENTS.md) for adopt-safe defaults)

**`workers/registry.json`** — copy from `workers/registry.json.example`; paths use `${CF_CONTROL_PLANE_ROOT}` or absolute paths

**`terraform/override.tf`** (optional, gitignored) — local backend when `backend.hcl` is not configured

## 3. Import existing zone (optional)

If the zone already exists in Cloudflare, Terraform uses a data source — no import needed for the zone itself.

For Email Routing already configured in the dashboard, copy `terraform/imports.tf.example` → `terraform/imports.tf` (gitignored) and import settings/rules before first apply. See `imports.tf.example` for ID formats.

## 4. Apply

```bash
bash scripts/plan-terraform.sh
bash scripts/apply-terraform.sh   # applies Terraform + verifies WAF block rule
```

Confirm Email Routing in the dashboard: **Email → Email Routing → status = Ready**.

## 5. Remote state (recommended)

Use `terraform/backend.hcl.example` → `terraform/backend.hcl` (gitignored) for R2/S3 remote state. Never commit `terraform.tfstate*`. Local-only dev can use gitignored `terraform/override.tf` with a `local` backend instead.

## 6. Wire worker apps

```bash
bash scripts/sync-kv-wrangler.sh
```

Or read IDs manually:

```bash
terraform -chdir=terraform output shared_kv_namespace_ids
```

Paste the `APP_STATE` id into `examples/cron-worker/wrangler.jsonc` (copy from `wrangler.jsonc.example` first).

Deploy the example worker:

```bash
bash scripts/deploy-worker.sh cron-worker
```

For your own app repo, register it in `workers/registry.json` and follow [WORKERS.md](WORKERS.md).
