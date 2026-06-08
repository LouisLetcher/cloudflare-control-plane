#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

AUTO_APPROVE="${AUTO_APPROVE:-0}"

# shellcheck source=scripts/lib/load-env.sh
source "${ROOT}/scripts/lib/load-env.sh"
load_cloudflare_env

echo "==> Preflight"
python3 -m tools.preflight || exit 1

echo "==> Policy checks"
python3 -m tools.policy_check terraform/terraform.tfvars || true

if [[ ! -f terraform/terraform.tfvars ]]; then
  echo "Missing terraform/terraform.tfvars" >&2
  exit 1
fi

BACKEND_ARGS=()
if [[ -f terraform/backend.hcl ]]; then
  BACKEND_ARGS=(-backend-config=backend.hcl)
else
  BACKEND_ARGS=(-backend=false)
fi

cd terraform
terraform init -input=false "${BACKEND_ARGS[@]}"
terraform plan -input=false -out=tfplan
echo ""
echo "Plan saved to terraform/tfplan"

if [[ "$AUTO_APPROVE" == "1" ]]; then
  terraform apply -input=false tfplan
  rm -f tfplan
  terraform output -json | python3 -m json.tool
else
  echo "Apply with: AUTO_APPROVE=1 bash scripts/apply-terraform.sh"
  echo "Or:          bash scripts/apply-terraform.sh  (interactive confirm)"
fi
