from __future__ import annotations

from pathlib import Path

from tools.policy_check import (
    check_access_when_admin_emails,
    check_no_catch_all_without_approval,
    check_waf_ruleset_conflict,
    check_worker_without_access,
    run_policies,
)


def test_catch_all_policy_violation() -> None:
    text = "enable_catch_all = true"
    assert check_no_catch_all_without_approval(text)


def test_catch_all_policy_ok() -> None:
    assert check_no_catch_all_without_approval("enable_catch_all = false") == []


def test_admin_emails_require_access() -> None:
    assert check_access_when_admin_emails({"admin_emails": ["a@b.com"], "enable_access": False})


def test_workers_require_access_when_subdomains() -> None:
    assert check_worker_without_access(["flex"], access_enabled=False)


def test_waf_ruleset_conflict() -> None:
    assert check_waf_ruleset_conflict(
        {"block_public_http": True, "manage_security_rulesets": True}
    )


def test_waf_ruleset_no_conflict() -> None:
    assert check_waf_ruleset_conflict({"block_public_http": True}) == []


def test_run_policies_example_file_passes() -> None:
    result = run_policies(Path("terraform/terraform.tfvars.example"))
    assert result["ok"] is True


def test_run_policies_missing_file_ok() -> None:
    result = run_policies(Path("/nonexistent.tfvars"))
    assert result["ok"] is True
