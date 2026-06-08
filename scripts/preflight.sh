#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export CF_PRIVATE_ROOT="$ROOT"
export PYTHONPATH="$ROOT${PYTHONPATH:+:$PYTHONPATH}"

if [[ -f "$ROOT/.env.cloudflare" ]]; then
  set -a
  # shellcheck disable=SC1091
  source <(grep -v '^#' "$ROOT/.env.cloudflare" | sed 's/^/export /')
  set +a
  export TF_VAR_cloudflare_api_token="${CLOUDFLARE_API_TOKEN:-}"
fi

exec python3 -m tools.preflight "$@"
