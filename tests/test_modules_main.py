from __future__ import annotations

import subprocess
import sys
from pathlib import Path
from unittest.mock import patch

from tools import preflight, registry, sync_wrangler
from tools.policy_check import run_policies


def test_preflight_main_module() -> None:
    with patch.object(sys, "argv", ["preflight"]), patch.object(preflight, "merge_results") as merge:
        merge.return_value = preflight.PreflightResult(ok=True)
        assert preflight.main() == 0


def test_registry_main_module(tmp_path: Path) -> None:
    reg = tmp_path / "registry.json"
    reg.write_text('{"workers":[{"name":"a","repo_path":"/tmp"}]}')
    with patch.object(sys, "argv", ["registry", str(reg)]):
        assert registry.main() == 0


def test_sync_wrangler_main_missing_registry() -> None:
    with patch.object(sys, "argv", ["sync_wrangler"]):
        with patch.object(Path, "cwd", return_value=Path("/nonexistent")):
            assert sync_wrangler.main() == 1


def test_run_policies_catch_all_violation(tmp_path: Path) -> None:
    tf = tmp_path / "tfvars"
    tf.write_text("enable_catch_all = true\n")
    result = run_policies(tf)
    assert not result["ok"]
