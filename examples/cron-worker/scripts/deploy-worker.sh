#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="${ROOT}/wrangler.jsonc"

if [[ ! -f "$CONFIG" ]]; then
  cp "${CONFIG}.example" "$CONFIG"
  echo "Created wrangler.jsonc from example — run sync-kv-wrangler.sh and update KV id" >&2
  exit 1
fi

cd "$ROOT"
exec npx wrangler deploy --config "$CONFIG"
