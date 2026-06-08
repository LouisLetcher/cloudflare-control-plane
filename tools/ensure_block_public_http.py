"""Verify or ensure zone-level HTTP block (WAF custom ruleset, legacy API fallback).

Primary path: `http_request_firewall_custom` ruleset managed by Terraform.
Fallback: legacy `/firewall/rules` when rulesets API is unavailable.
"""

from __future__ import annotations

import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

from tools.telemetry import get_logger

logger = get_logger(__name__)

RULE_DESCRIPTION = "Deny all public web traffic"
FILTER_DESCRIPTION = "Deny all public web traffic"
EXPRESSION = "true"


def _cf_request(token: str, method: str, path: str, body: dict | list | None = None) -> dict:
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(
        f"https://api.cloudflare.com/client/v4{path}",
        data=data,
        method=method,
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        },
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read().decode())


def _read_tfvars_flag(path: Path, name: str) -> bool:
    if not path.is_file():
        return False
    for line in path.read_text().splitlines():
        line = line.split("#", 1)[0].strip()
        if not line.startswith(f"{name} "):
            continue
        if "=" not in line:
            continue
        _, value = line.split("=", 1)
        value = value.strip().lower()
        return value in {"true", "1", "yes"}
    return False


def _zone_id(token: str, zone_name: str) -> str:
    body = _cf_request(token, "GET", f"/zones?name={zone_name}")
    zones = body.get("result") or []
    if not zones:
        raise RuntimeError(f"Zone not found: {zone_name}")
    return zones[0]["id"]


def _find_ruleset_block_rule(rules: list[dict]) -> dict | None:
    for rule in rules:
        if rule.get("action") != "block" or not rule.get("enabled", True):
            continue
        if rule.get("expression") != EXPRESSION:
            continue
        desc = rule.get("description") or ""
        if "Deny all public web traffic" in desc:
            return rule
    return None


def _find_legacy_block_rule(rules: list[dict]) -> dict | None:
    for rule in rules:
        filt = rule.get("filter") or {}
        if rule.get("action") != "block":
            continue
        if filt.get("expression") != EXPRESSION:
            continue
        desc = rule.get("description") or filt.get("description") or ""
        if "Deny all public web traffic" in desc:
            return rule
    return None


def check_ruleset_block(token: str, zone_id: str) -> dict | None:
    try:
        body = _cf_request(
            token,
            "GET",
            f"/zones/{zone_id}/rulesets/phases/http_request_firewall_custom/entrypoint",
        )
    except urllib.error.HTTPError as exc:
        if exc.code in {403, 404}:
            return None
        raise
    if not body.get("success"):
        return None
    ruleset = body.get("result") or {}
    match = _find_ruleset_block_rule(ruleset.get("rules") or [])
    if not match:
        return None
    return {
        "status": "exists",
        "via": "ruleset",
        "ruleset_id": ruleset.get("id"),
        "rule_id": match.get("id"),
    }


def ensure_legacy_block(token: str, zone_id: str) -> dict:
    body = _cf_request(token, "GET", f"/zones/{zone_id}/firewall/rules")
    if not body.get("success"):
        raise RuntimeError(f"List firewall rules failed: {body.get('errors')}")

    existing = _find_legacy_block_rule(body.get("result") or [])
    if existing:
        filt = existing.get("filter") or {}
        return {
            "status": "exists",
            "via": "legacy_firewall",
            "rule_id": existing["id"],
            "filter_id": filt.get("id"),
        }

    filter_body = _cf_request(
        token,
        "POST",
        f"/zones/{zone_id}/filters",
        [{"expression": EXPRESSION, "description": FILTER_DESCRIPTION, "paused": False}],
    )
    if not filter_body.get("success"):
        raise RuntimeError(f"Create filter failed: {filter_body.get('errors')}")
    filter_id = filter_body["result"][0]["id"]

    rule_body = _cf_request(
        token,
        "POST",
        f"/zones/{zone_id}/firewall/rules",
        [
            {
                "filter": {"id": filter_id},
                "action": "block",
                "description": RULE_DESCRIPTION,
                "priority": 1,
                "paused": False,
            }
        ],
    )
    if not rule_body.get("success"):
        raise RuntimeError(f"Create firewall rule failed: {rule_body.get('errors')}")

    created = rule_body["result"][0]
    return {
        "status": "created",
        "via": "legacy_firewall",
        "rule_id": created["id"],
        "filter_id": filter_id,
    }


def ensure_block_public_http(token: str, zone_id: str) -> dict:
    ruleset = check_ruleset_block(token, zone_id)
    if ruleset:
        logger.info(
            "Block-all WAF custom rule present",
            extra={"extra_fields": ruleset},
        )
        return ruleset

    logger.warning(
        "Ruleset block rule missing; falling back to legacy firewall API",
        extra={"extra_fields": {"zone_id": zone_id}},
    )
    return ensure_legacy_block(token, zone_id)


def main() -> int:
    root = Path(
        os.environ.get("CF_PRIVATE_ROOT")
        or os.environ.get("CF_CONTROL_PLANE_ROOT")
        or Path(__file__).resolve().parent.parent
    )
    token = os.environ.get("CLOUDFLARE_API_TOKEN") or os.environ.get("TF_VAR_cloudflare_api_token")
    zone_name = os.environ.get("CLOUDFLARE_ZONE_NAME", "")
    tfvars = root / "terraform" / "terraform.tfvars"

    if not _read_tfvars_flag(tfvars, "block_public_http"):
        print(json.dumps({"ok": True, "skipped": True, "reason": "block_public_http=false"}))
        return 0

    if not token or token.startswith("your-"):
        print(json.dumps({"ok": False, "error": "CLOUDFLARE_API_TOKEN missing"}))
        return 1

    if not zone_name:
        env_file = root / ".env"
        if env_file.is_file():
            match = re.search(r"^CLOUDFLARE_ZONE_NAME=(.+)$", env_file.read_text(), re.M)
            if match:
                zone_name = match.group(1).strip().strip('"').strip("'")

    if not zone_name:
        print(json.dumps({"ok": False, "error": "CLOUDFLARE_ZONE_NAME missing"}))
        return 1

    try:
        zone_id = _zone_id(token, zone_name)
        result = ensure_block_public_http(token, zone_id)
        print(json.dumps({"ok": True, "zone_id": zone_id, **result}, indent=2))
        return 0
    except (urllib.error.HTTPError, RuntimeError, urllib.error.URLError) as exc:
        print(json.dumps({"ok": False, "error": str(exc)}, indent=2))
        return 1


if __name__ == "__main__":
    sys.exit(main())
