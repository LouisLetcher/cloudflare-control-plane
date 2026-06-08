from __future__ import annotations

import json
from pathlib import Path
from unittest.mock import MagicMock, patch

import pytest

from tools.preflight import (
    PreflightResult,
    check_registry,
    check_tfvars,
    check_token,
    merge_results,
)


def test_check_token_rejects_placeholder() -> None:
    result = check_token("your-cloudflare-api-token")
    assert not result.ok
    assert any("placeholder" in e.lower() for e in result.errors)


def test_check_token_rejects_empty() -> None:
    result = check_token(None)
    assert not result.ok


@patch("tools.preflight._cf_api")
def test_check_token_accepts_valid(mock_api: MagicMock) -> None:
    mock_api.return_value = {"success": True, "result": {"status": "active"}}
    result = check_token("valid-token")
    assert result.ok
    assert result.errors == []


def test_check_tfvars_missing_file(tmp_path: Path) -> None:
    result = check_tfvars(tmp_path / "missing.tfvars")
    assert not result.ok


def test_check_tfvars_warns_placeholders(tmp_path: Path) -> None:
    path = tmp_path / "terraform.tfvars"
    path.write_text('account_id = "REPLACE_WITH_ACCOUNT_ID"\n')
    result = check_tfvars(path)
    assert result.ok
    assert any("REPLACE" in w for w in result.warnings)


def test_check_registry_invalid_json(tmp_path: Path) -> None:
    path = tmp_path / "registry.json"
    path.write_text("{not json")
    result = check_registry(path)
    assert not result.ok


def test_check_registry_missing_repo_warns(tmp_path: Path) -> None:
    path = tmp_path / "registry.json"
    path.write_text(json.dumps({"workers": [{"name": "x", "repo_path": "/no/such/path", "kv_binding": "K"}]}))
    result = check_registry(path)
    assert result.ok
    assert result.warnings


def test_merge_results_combines_errors() -> None:
    a = PreflightResult(ok=False, errors=["a"])
    b = PreflightResult(ok=True, warnings=["w"])
    merged = merge_results(a, b)
    assert not merged.ok
    assert merged.errors == ["a"]
    assert merged.warnings == ["w"]


def test_merge_results_nan_inf_edge_cases() -> None:
    """Regression: empty merge stays ok."""
    merged = merge_results(PreflightResult(), PreflightResult())
    assert merged.ok
    assert merged.errors == []


def test_check_token_http_error() -> None:
    import urllib.error

    with patch("tools.preflight._cf_api", side_effect=urllib.error.HTTPError(None, 403, "", {}, None)):
        result = check_token("bad")
        assert not result.ok
        assert any("403" in e for e in result.errors)
