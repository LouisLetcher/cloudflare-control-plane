"""Preflight checks before terraform apply (idempotent, read-only)."""

from __future__ import annotations

import json
import os
import re
import sys
import urllib.error
import urllib.request
from dataclasses import dataclass, field
from pathlib import Path

from tools.telemetry import get_logger, get_tracer

logger = get_logger(__name__)
tracer = get_tracer(__name__)

EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


@dataclass
class PreflightResult:
    ok: bool = True
    errors: list[str] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)

    def fail(self, msg: str) -> None:
        self.ok = False
        self.errors.append(msg)

    def warn(self, msg: str) -> None:
        self.warnings.append(msg)


def _cf_api(token: str, path: str) -> dict:
    req = urllib.request.Request(
        f"https://api.cloudflare.com/client/v4{path}",
        headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read().decode())


def check_token(token: str | None) -> PreflightResult:
    result = PreflightResult()
    with tracer.start_as_current_span("preflight.check_token"):
        if not token or token.startswith("your-"):
            result.fail("CLOUDFLARE_API_TOKEN missing or placeholder")
            return result
        try:
            body = _cf_api(token, "/user/tokens/verify")
            if not body.get("success"):
                result.fail(f"Token verify failed: {body.get('errors')}")
            else:
                logger.info("Token valid", extra={"extra_fields": {"status": body.get("result", {}).get("status")}})
        except urllib.error.HTTPError as exc:
            result.fail(f"Token HTTP error: {exc.code}")
        except urllib.error.URLError as exc:
            result.fail(f"Token network error: {exc.reason}")
    return result


def check_tfvars(path: Path) -> PreflightResult:
    result = PreflightResult()
    with tracer.start_as_current_span("preflight.check_tfvars"):
        if not path.is_file():
            result.fail(f"Missing {path}")
            return result
        text = path.read_text()
        for placeholder in ("REPLACE_WITH_ACCOUNT_ID", "example.com", "you@gmail.com"):
            if placeholder in text:
                result.warn(f"terraform.tfvars still contains placeholder: {placeholder}")
        if "email_destination" in text:
            for line in text.splitlines():
                if "email_destination" in line and "=" in line:
                    _, val = line.split("=", 1)
                    val = val.strip().strip('"')
                    if val and not EMAIL_RE.match(val):
                        result.warn(f"email_destination may be invalid: {val}")
    return result


def check_registry(path: Path) -> PreflightResult:
    result = PreflightResult()
    with tracer.start_as_current_span("preflight.check_registry"):
        if not path.is_file():
            result.warn(f"Optional registry missing: {path}")
            return result
        try:
            data = json.loads(path.read_text())
        except json.JSONDecodeError as exc:
            result.fail(f"Invalid registry JSON: {exc}")
            return result
        for worker in data.get("workers", []):
            repo = worker.get("repo_path", "").replace("~", str(Path.home()))
            if not Path(repo).is_dir():
                result.warn(f"Worker repo not found: {worker.get('name')} -> {repo}")
            if "kv_binding" in worker and not worker.get("kv_binding"):
                result.fail(f"Worker {worker.get('name')} missing kv_binding")
    return result


def merge_results(*items: PreflightResult) -> PreflightResult:
    merged = PreflightResult()
    for item in items:
        merged.errors.extend(item.errors)
        merged.warnings.extend(item.warnings)
    merged.ok = len(merged.errors) == 0
    return merged


def main() -> int:
    root = Path(os.environ.get("CF_PRIVATE_ROOT", Path.cwd()))
    token = os.environ.get("CLOUDFLARE_API_TOKEN") or os.environ.get("TF_VAR_cloudflare_api_token")

    with tracer.start_as_current_span("preflight.run"):
        result = merge_results(
            check_token(token),
            check_tfvars(root / "terraform" / "terraform.tfvars"),
            check_registry(root / "workers" / "registry.json"),
        )
        for warning in result.warnings:
            logger.warning(warning, extra={"extra_fields": {"kind": "warning"}})
        for error in result.errors:
            logger.error(error, extra={"extra_fields": {"kind": "error"}})

    print(json.dumps({"ok": result.ok, "errors": result.errors, "warnings": result.warnings}, indent=2))
    return 0 if result.ok else 1


if __name__ == "__main__":
    sys.exit(main())
