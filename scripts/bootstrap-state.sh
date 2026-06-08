#!/usr/bin/env bash
# Bootstrap R2 bucket for Terraform remote state (run once with admin token).
set -euo pipefail

ACCOUNT_ID="${1:-}"
BUCKET="${2:-terraform-state}"

if [[ -z "$ACCOUNT_ID" ]]; then
  echo "Usage: $0 <account_id> [bucket_name]" >&2
  exit 1
fi

if [[ -z "${CLOUDFLARE_API_TOKEN:-}" ]]; then
  echo "Set CLOUDFLARE_API_TOKEN" >&2
  exit 1
fi

echo "Create R2 bucket via dashboard or:"
echo "  wrangler r2 bucket create $BUCKET"
echo ""
echo "Then copy terraform/backend.hcl.example -> terraform/backend.hcl"
echo "Set bucket, key, and endpoints.s3 to https://${ACCOUNT_ID}.r2.cloudflarestorage.com"
echo "Re-run: cd terraform && terraform init -backend-config=backend.hcl -migrate-state"
