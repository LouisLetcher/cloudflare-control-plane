"""Sync Terraform KV outputs into app wrangler.jsonc (idempotent)."""

from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

from tools.telemetry import get_logger, get_tracer

logger = get_logger(__name__)
tracer = get_tracer(__name__)


def load_registry(registry_path: Path) -> list[dict]:
    data = json.loads(registry_path.read_text())
    return list(data.get("workers", []))


def terraform_kv_ids(terraform_dir: Path) -> dict[str, str]:
    proc = subprocess.run(
        ["terraform", "output", "-json", "shared_kv_namespace_ids"],
        cwd=terraform_dir,
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(proc.stderr.strip() or "terraform output failed")
    return json.loads(proc.stdout or "{}")


def patch_wrangler_kv(wrangler_path: Path, binding: str, namespace_id: str) -> bool:
    if not wrangler_path.is_file():
        raise FileNotFoundError(wrangler_path)
    text = wrangler_path.read_text()
    pattern = re.compile(
        rf'(\{{\s*"binding"\s*:\s*"{re.escape(binding)}"\s*,\s*"id"\s*:\s*")[^"]*("\s*\}})',
    )
    if not pattern.search(text):
        raise ValueError(f'KV binding "{binding}" not found in {wrangler_path}')
    updated = pattern.sub(rf"\g<1>{namespace_id}\g<2>", text, count=1)
    if updated == text:
        return False
    wrangler_path.write_text(updated)
    return True


def sync_worker(worker: dict, kv_ids: dict[str, str], dry_run: bool = False) -> dict:
    binding = worker.get("kv_binding")
    if not binding:
        return {"name": worker["name"], "skipped": True, "reason": "no kv_binding"}

    namespace_id = kv_ids.get(binding)
    if not namespace_id:
        raise KeyError(f'KV title "{binding}" not in terraform output')

    repo = Path(worker["repo_path"].replace("~", str(Path.home())))
    wrangler = repo / worker.get("wrangler_config", "wrangler.jsonc")
    with tracer.start_as_current_span("sync_wrangler.patch") as span:
        span.set_attribute("worker.name", worker["name"])
        span.set_attribute("kv.binding", binding)
        if dry_run:
            return {"name": worker["name"], "wrangler": str(wrangler), "kv_id": namespace_id, "dry_run": True}
        changed = patch_wrangler_kv(wrangler, binding, namespace_id)
        logger.info(
            "Patched wrangler KV",
            extra={"extra_fields": {"worker": worker["name"], "binding": binding, "changed": changed}},
        )
        return {"name": worker["name"], "changed": changed, "kv_id": namespace_id}


def main() -> int:
    root = Path.cwd()
    registry_path = root / "workers" / "registry.json"
    dry_run = "--dry-run" in sys.argv

    with tracer.start_as_current_span("sync_wrangler.run"):
        if not registry_path.is_file():
            logger.error("Missing workers/registry.json")
            return 1
        workers = load_registry(registry_path)
        kv_ids = terraform_kv_ids(root / "terraform")
        results = [sync_worker(w, kv_ids, dry_run=dry_run) for w in workers]
        print(json.dumps({"results": results}, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
