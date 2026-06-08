#!/usr/bin/env bash
# Fail if staged files include secrets or local runtime artifacts.
set -euo pipefail

blocked=0
while IFS= read -r path; do
  [[ -z "$path" ]] && continue
  case "$path" in
    .env)
      echo "pre-commit: refuse to commit $path (use .env.example for templates)"
      blocked=1
      ;;
    .env.*)
      if [[ "$path" != ".env.example" && "$path" != ".env.cloudflare.example" ]]; then
        echo "pre-commit: refuse to commit $path (use *.example templates)"
        blocked=1
      fi
      ;;
    .env.cloudflare)
      echo "pre-commit: refuse to commit $path (use .env.cloudflare.example)"
      blocked=1
      ;;
    wrangler.jsonc)
      echo "pre-commit: refuse to commit $path"
      blocked=1
      ;;
    terraform/terraform.tfvars|terraform/*.auto.tfvars)
      echo "pre-commit: refuse to commit $path (use terraform.tfvars.example)"
      blocked=1
      ;;
    terraform/backend.hcl|terraform/imports.tf)
      echo "pre-commit: refuse to commit $path"
      blocked=1
      ;;
    terraform/terraform.tfstate*|terraform/.terraform/*)
      echo "pre-commit: refuse to commit $path"
      blocked=1
      ;;
    workers/registry.json)
      echo "pre-commit: refuse to commit $path (use registry.json.example; copy locally)"
      blocked=1
      ;;
    data/*|.wrangler/*|node_modules/*)
      echo "pre-commit: refuse to commit local runtime path $path"
      blocked=1
      ;;
    kingfisher*.sarif)
      echo "pre-commit: refuse to commit $path (SARIF may contain secret snippets)"
      blocked=1
      ;;
  esac
done < <(git diff --cached --name-only --diff-filter=ACMR)

if [[ "$blocked" -ne 0 ]]; then
  exit 1
fi
