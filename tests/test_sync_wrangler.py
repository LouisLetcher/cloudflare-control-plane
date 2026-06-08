from __future__ import annotations

import json
from pathlib import Path
from unittest.mock import patch

import pytest

from tools.sync_wrangler import patch_wrangler_kv, sync_worker, terraform_kv_ids


def test_patch_wrangler_kv_updates_id(tmp_path: Path) -> None:
    wrangler = tmp_path / "wrangler.jsonc"
    wrangler.write_text('{"kv_namespaces":[{"binding":"APP_STATE","id":"old"}]}')
    changed = patch_wrangler_kv(wrangler, "APP_STATE", "new-id")
    assert changed
    assert '"new-id"' in wrangler.read_text()


def test_patch_wrangler_kv_idempotent_when_unchanged(tmp_path: Path) -> None:
    wrangler = tmp_path / "wrangler.jsonc"
    wrangler.write_text('{"kv_namespaces":[{"binding":"APP_STATE","id":"same"}]}')
    changed = patch_wrangler_kv(wrangler, "APP_STATE", "same")
    assert not changed


def test_patch_wrangler_missing_binding(tmp_path: Path) -> None:
    wrangler = tmp_path / "wrangler.jsonc"
    wrangler.write_text("{}")
    with pytest.raises(ValueError):
        patch_wrangler_kv(wrangler, "MISSING", "id")


def test_sync_worker_skips_without_binding() -> None:
    result = sync_worker({"name": "x", "repo_path": "/tmp"}, {"K": "id"})
    assert result["skipped"]


@patch("subprocess.run")
def test_terraform_kv_ids_parses_json(mock_run) -> None:
    mock_run.return_value.returncode = 0
    mock_run.return_value.stdout = json.dumps({"APP_STATE": "abc"})
    assert terraform_kv_ids(Path(".")) == {"APP_STATE": "abc"}


def test_sync_worker_dry_run(tmp_path: Path) -> None:
    repo = tmp_path / "app"
    repo.mkdir()
    (repo / "wrangler.jsonc").write_text('{"kv_namespaces":[{"binding":"APP_STATE","id":"x"}]}')
    worker = {
        "name": "app",
        "repo_path": str(repo),
        "kv_binding": "APP_STATE",
    }
    result = sync_worker(worker, {"APP_STATE": "new"}, dry_run=True)
    assert result["dry_run"]
    assert result["kv_id"] == "new"
