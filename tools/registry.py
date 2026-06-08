"""Validate workers/registry.json against JSON Schema (registry v2)."""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any

from tools.telemetry import get_logger, get_tracer

logger = get_logger(__name__)
tracer = get_tracer(__name__)

SCHEMA: dict[str, Any] = {
    "type": "object",
    "required": ["workers"],
    "properties": {
        "workers": {
            "type": "array",
            "items": {
                "type": "object",
                "required": ["name", "repo_path"],
                "properties": {
                    "name": {"type": "string", "minLength": 1},
                    "repo_path": {"type": "string", "minLength": 1},
                    "subdomain": {"type": "string"},
                    "kv_binding": {"type": "string"},
                    "wrangler_config": {"type": "string", "default": "wrangler.jsonc"},
                    "env_file": {"type": "string"},
                    "notes": {"type": "string"},
                },
            },
        }
    },
}


def _validate_type(name: str, value: Any, expected: str) -> list[str]:
    if expected == "string" and not isinstance(value, str):
        return [f"{name}: expected string"]
    if expected == "array" and not isinstance(value, list):
        return [f"{name}: expected array"]
    if expected == "object" and not isinstance(value, dict):
        return [f"{name}: expected object"]
    return []


def validate_schema(data: dict[str, Any], schema: dict[str, Any], path: str = "") -> list[str]:
    errors: list[str] = []
    for key in schema.get("required", []):
        if key not in data:
            errors.append(f"{path}.{key} is required".strip("."))
    for key, spec in schema.get("properties", {}).items():
        if key not in data:
            continue
        val = data[key]
        errors.extend(_validate_type(f"{path}.{key}".strip("."), val, spec.get("type", "string")))
        if spec.get("type") == "object" and isinstance(val, dict):
            errors.extend(validate_schema(val, spec, f"{path}.{key}".strip(".")))
        if spec.get("type") == "array" and key == "workers" and isinstance(val, list):
            item_schema = spec.get("items", {})
            for idx, item in enumerate(val):
                if isinstance(item, dict):
                    errors.extend(validate_schema(item, item_schema, f"workers[{idx}]"))
                    name = item.get("name")
                    if isinstance(name, str) and len(name) < 1:
                        errors.append(f"workers[{idx}].name must not be empty")
    return errors


def load_registry(path: Path) -> dict[str, Any]:
    return json.loads(path.read_text())


def main() -> int:
    registry_path = Path(sys.argv[1] if len(sys.argv) > 1 else "workers/registry.json.example")
    with tracer.start_as_current_span("registry.validate"):
        data = load_registry(registry_path)
        errors = validate_schema(data, SCHEMA)
        if errors:
            for err in errors:
                logger.error(err, extra={"extra_fields": {"registry": str(registry_path)}})
            return 1
        logger.info("Registry valid", extra={"extra_fields": {"workers": len(data.get("workers", []))}})
    return 0


if __name__ == "__main__":
    sys.exit(main())
