#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/lib/load-env.sh
source "${ROOT}/scripts/lib/load-env.sh"
load_cloudflare_env
export CF_PRIVATE_ROOT="$ROOT"

exec python3 -m tools.preflight "$@"
