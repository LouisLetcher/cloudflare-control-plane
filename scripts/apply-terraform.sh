#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/lib/load-env.sh
source "${ROOT}/scripts/lib/load-env.sh"
load_cloudflare_env
cd "$ROOT"

if [[ "${AUTO_APPROVE:-0}" != "1" ]]; then
  read -r -p "Apply terraform plan? [y/N] " confirm
  if [[ "${confirm,,}" != "y" ]]; then
    echo "Aborted."
    exit 1
  fi
fi

bash scripts/plan-terraform.sh

cd terraform
if [[ ! -f tfplan ]]; then
  echo "No tfplan — run plan first" >&2
  exit 1
fi

terraform apply -input=false tfplan
rm -f tfplan

cd "$ROOT"
echo ""
echo "==> Verify HTTP block rule (WAF ruleset or legacy fallback)"
python3 -m tools.ensure_block_public_http || exit 1

echo ""
echo "==> Outputs"
terraform -chdir=terraform output -json | python3 -m json.tool

echo ""
echo "==> Sync KV to worker wrangler configs (optional)"
echo "    bash scripts/sync-kv-wrangler.sh"
