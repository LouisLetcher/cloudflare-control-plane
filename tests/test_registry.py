from __future__ import annotations

import json
from pathlib import Path

import pytest

from tools.registry import load_registry, validate_schema, SCHEMA


def test_registry_example_valid() -> None:
    path = Path("workers/registry.json.example")
    data = load_registry(path)
    errors = validate_schema(data, SCHEMA)
    assert errors == []


def test_registry_rejects_missing_workers() -> None:
    errors = validate_schema({}, SCHEMA)
    assert any("workers" in e for e in errors)


def test_registry_rejects_empty_name() -> None:
    data = {"workers": [{"name": "", "repo_path": "/tmp"}]}
    errors = validate_schema(data, SCHEMA)
    assert errors


def test_registry_accepts_minimal_worker() -> None:
    data = {"workers": [{"name": "app", "repo_path": "/tmp/app"}]}
    assert validate_schema(data, SCHEMA) == []


def test_load_registry_file_not_found() -> None:
    with pytest.raises(FileNotFoundError):
        load_registry(Path("/nonexistent/registry.json"))
