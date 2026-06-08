.PHONY: setup plan apply verify fmt preflight sync-kv test policy deploy-worker deploy-email-router

setup:
	bash scripts/setup-dev.sh

plan:
	bash scripts/plan-terraform.sh

apply:
	bash scripts/apply-terraform.sh

verify:
	bash scripts/verify-zone.sh

preflight:
	bash scripts/preflight.sh

sync-kv:
	bash scripts/sync-kv-wrangler.sh

test:
	pytest

policy:
	python3 -m tools.policy_check terraform/terraform.tfvars.example

fmt:
	terraform -chdir=terraform fmt -recursive

deploy-worker:
	@test -n "$(WORKER)" || (echo "Usage: make deploy-worker WORKER=cron-worker" && exit 1)
	bash scripts/deploy-worker.sh $(WORKER)

deploy-email-router:
	bash scripts/sync-kv-wrangler.sh --dry-run || true
	npm install
	cp -n workers/email-router/wrangler.jsonc.example workers/email-router/wrangler.jsonc || true
	npx wrangler deploy --config workers/email-router/wrangler.jsonc
