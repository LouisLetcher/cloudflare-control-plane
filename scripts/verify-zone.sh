#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/terraform"

if [[ ! -f terraform.tfvars ]]; then
  echo "Configure terraform/terraform.tfvars first." >&2
  exit 1
fi

terraform init -input=false >/dev/null
STATUS="$(terraform output -raw email_routing_status 2>/dev/null || echo unknown)"
ZONE="$(terraform output -raw zone_name 2>/dev/null || echo unknown)"

echo "Zone:              $ZONE"
echo "Email routing:     $STATUS"
echo ""
terraform output -json shared_kv_namespace_ids 2>/dev/null | python3 -m json.tool || true
