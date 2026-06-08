#!/usr/bin/env bash
# Deploy a worker app registered in workers/registry.json.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REGISTRY="${ROOT}/workers/registry.json"

if [[ ! -f "$REGISTRY" ]]; then
  echo "Missing $REGISTRY — copy workers/registry.json.example" >&2
  exit 1
fi

WORKER_NAME="${1:-}"
if [[ -z "$WORKER_NAME" ]]; then
  echo "Usage: $0 <worker-name>" >&2
  echo "Registered workers:" >&2
  python3 - "$REGISTRY" <<'PY'
import json, sys
from pathlib import Path
data = json.loads(Path(sys.argv[1]).read_text())
for item in data.get("workers", []):
    print(f"  - {item['name']}: {item.get('repo_path', '?')}")
PY
  exit 1
fi

REPO_PATH="$(python3 - "$WORKER_NAME" "$REGISTRY" "$ROOT" <<'PY'
import json, os, sys
from pathlib import Path

name, registry, root = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
data = json.loads(registry.read_text())
for item in data.get("workers", []):
    if item["name"] != name:
        continue
    path = item["repo_path"]
    path = path.replace("~", str(Path.home()))
    path = path.replace("${CF_CONTROL_PLANE_ROOT}", os.environ.get("CF_CONTROL_PLANE_ROOT", str(root)))
    print(path)
    break
PY
)"

if [[ -z "$REPO_PATH" ]]; then
  echo "Worker '$WORKER_NAME' not found in registry" >&2
  exit 1
fi

if [[ "$REPO_PATH" != /* ]]; then
  REPO_PATH="${ROOT}/${REPO_PATH#./}"
fi

if [[ ! -d "$REPO_PATH" ]]; then
  echo "Worker '$WORKER_NAME' repo_path missing: $REPO_PATH" >&2
  exit 1
fi

DEPLOY_SCRIPT="${REPO_PATH}/scripts/deploy-worker.sh"
if [[ -x "$DEPLOY_SCRIPT" ]]; then
  echo "==> Deploying $WORKER_NAME from $REPO_PATH"
  exec "$DEPLOY_SCRIPT"
fi

WRANGLER_CONFIG="$(python3 - "$WORKER_NAME" "$REGISTRY" <<'PY'
import json, sys
from pathlib import Path
name, registry = sys.argv[1], Path(sys.argv[2])
data = json.loads(registry.read_text())
for item in data.get("workers", []):
    if item["name"] == name:
        print(item.get("wrangler_config", "wrangler.jsonc"))
        break
PY
)"

if [[ ! -f "${REPO_PATH}/${WRANGLER_CONFIG}" ]]; then
  EXAMPLE="${REPO_PATH}/${WRANGLER_CONFIG}.example"
  if [[ -f "$EXAMPLE" ]]; then
    cp -n "$EXAMPLE" "${REPO_PATH}/${WRANGLER_CONFIG}"
    echo "Created ${WRANGLER_CONFIG} from example — set KV ids before deploy" >&2
  fi
fi

echo "==> Deploying $WORKER_NAME via wrangler ($REPO_PATH)"
cd "$REPO_PATH"
exec npx wrangler deploy --config "$WRANGLER_CONFIG"
