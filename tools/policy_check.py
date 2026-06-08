"""Policy-as-code checks for cloudflare-control-plane guardrails."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Any

from tools.telemetry import get_logger, get_tracer

logger = get_logger(__name__)
tracer = get_tracer(__name__)

_BOOL_RE = re.compile(
    r"^(enable_catch_all|enable_access|block_public_http|manage_security_rulesets)\s*=\s*(true|false)\s*$",
    re.MULTILINE,
)


def _normalize(text: str) -> str:
    return re.sub(r"\s+", "", text.lower())


def check_no_catch_all_without_approval(tfvars_text: str) -> list[str]:
    if _normalize("enable_catch_all=true") in _normalize(tfvars_text):
        return ["enable_catch_all=true requires explicit operator approval"]
    return []


def check_access_when_admin_emails(tfvars: dict[str, Any]) -> list[str]:
    emails = tfvars.get("admin_emails") or []
    if emails and not tfvars.get("enable_access", True):
        return ["admin_emails set but enable_access=false — Access bypass risk"]
    return []


def check_worker_without_access(subdomains: list[str], access_enabled: bool) -> list[str]:
    if subdomains and not access_enabled:
        return ["worker_subdomains configured without enable_access — admin routes exposed at edge"]
    return []


def check_waf_ruleset_conflict(tfvars: dict[str, Any]) -> list[str]:
    if tfvars.get("block_public_http") and tfvars.get("manage_security_rulesets"):
        return [
            "block_public_http and manage_security_rulesets cannot both be true "
            "— one http_request_firewall_custom entrypoint ruleset per zone"
        ]
    return []


def parse_tfvars_simple(path: Path) -> dict[str, Any]:
    data: dict[str, Any] = {}
    if not path.is_file():
        return data
    text = path.read_text()
    for key, val in _BOOL_RE.findall(text):
        data[key] = val == "true"
    if re.search(r"admin_emails\s*=\s*\[", text) and "[]" not in text.split("admin_emails", 1)[1].split("\n", 1)[0]:
        data["admin_emails"] = ["configured"]
    if re.search(r"worker_subdomains\s*=\s*\[", text) and "[]" not in text.split("worker_subdomains", 1)[1].split("\n", 3)[0]:
        data["worker_subdomains"] = ["configured"]
    return data


def run_policies(tfvars_path: Path) -> dict[str, Any]:
    text = tfvars_path.read_text() if tfvars_path.is_file() else ""
    parsed = parse_tfvars_simple(tfvars_path)
    violations: list[str] = []
    violations.extend(check_no_catch_all_without_approval(text))
    violations.extend(check_access_when_admin_emails(parsed))
    violations.extend(
        check_worker_without_access(
            parsed.get("worker_subdomains", []),
            parsed.get("enable_access", False),
        )
    )
    violations.extend(check_waf_ruleset_conflict(parsed))
    return {"ok": len(violations) == 0, "violations": violations}


def main() -> int:
    path = Path(sys.argv[1] if len(sys.argv) > 1 else "terraform/terraform.tfvars.example")
    with tracer.start_as_current_span("policy_check.run"):
        result = run_policies(path)
        logger.info("Policy check complete", extra={"extra_fields": result})
        print(json.dumps(result, indent=2))
    return 0 if result["ok"] else 1


if __name__ == "__main__":
    sys.exit(main())
