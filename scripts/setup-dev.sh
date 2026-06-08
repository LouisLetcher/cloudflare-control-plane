#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

install_pre_commit() {
  command -v pre-commit >/dev/null 2>&1 && return 0
  if command -v brew >/dev/null 2>&1; then
    brew install pre-commit shellcheck
    return 0
  fi
  pip3 install --user pre-commit
}

install_pre_commit
pre-commit install --install-hooks 2>/dev/null || pre-commit install

python3 -m venv .venv
.venv/bin/pip install -q -r requirements-dev.txt

if command -v terraform >/dev/null 2>&1; then
  terraform -chdir=terraform init -backend=false
  terraform -chdir=terraform fmt -recursive
fi

cp -n .env.example .env 2>/dev/null || true
cp -n .env.cloudflare.example .env.cloudflare 2>/dev/null || true
cp -n terraform/terraform.tfvars.example terraform/terraform.tfvars 2>/dev/null || true
cp -n terraform/backend.hcl.example terraform/backend.hcl 2>/dev/null || true
cp -n workers/registry.json.example workers/registry.json 2>/dev/null || true

# Expand ${HOME} in registry for local machine
if [[ -f workers/registry.json ]]; then
  python3 - <<'PY'
import json, os
from pathlib import Path
p = Path("workers/registry.json")
data = json.loads(p.read_text())
for w in data.get("workers", []):
    w["repo_path"] = w.get("repo_path", "").replace("${HOME}", os.environ["HOME"]).replace("${CF_PRIVATE_ROOT}", os.getcwd())
p.write_text(json.dumps(data, indent=2) + "\n")
PY
fi

echo ""
echo "Setup complete."
echo "  1. Edit .env, .env.cloudflare, terraform/terraform.tfvars"
echo "  2. bash scripts/preflight.sh"
echo "  3. bash scripts/plan-terraform.sh"
