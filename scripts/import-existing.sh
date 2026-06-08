#!/usr/bin/env bash
# Generate import snippets for existing Cloudflare resources.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ACCOUNT_ID="${1:-}"
ZONE_ID="${2:-}"

if [[ -z "$ACCOUNT_ID" || -z "$ZONE_ID" ]]; then
  echo "Usage: $0 <account_id> <zone_id>" >&2
  echo "Creates terraform/imports.tf from detected resources (manual review required)." >&2
  exit 1
fi

OUT="$ROOT/terraform/imports.tf"
cat > "$OUT" <<EOF
# AUTO-GENERATED — review before apply
# import {
#   to = cloudflare_email_routing_settings.main
#   id = "$ZONE_ID"
# }
#
# import {
#   to = cloudflare_workers_kv_namespace.shared["APP_STATE"]
#   id = "$ACCOUNT_ID/<kv_id_from_wrangler>"
# }
EOF

echo "Wrote template $OUT — fill KV ids from: npx wrangler kv namespace list"
