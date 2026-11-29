"""Static contracts for the cross-platform workflow updater."""

from __future__ import annotations

import json
import re
from pathlib import Path

import pytest


REPO_ROOT = Path(__file__).resolve().parents[3]
AUToupdate = REPO_ROOT / "install_and_autosync"


def _script(name: str) -> str:
    return (AUToupdate / name).read_text(encoding="utf-8")


def test_hook_template_uses_a_portable_home_path() -> None:
    template = json.loads(
        (REPO_ROOT / ".cursor" / "hooks" / "hooks.json.example").read_text(
            encoding="utf-8"
        )
    )
    commands = [
        entry["command"]
        for entries in template["hooks"].values()
        for entry in entries
        if ".cursor" in entry.get("command", "")
    ]

    assert commands
    assert all("%USERPROFILE%" not in command for command in commands)
    assert all(
        "$env:USERPROFILE" in command
        or "$HOME" in command
        or "os.path.expanduser('~')" in command
        or 'os.path.expanduser("~")' in command
        for command in commands
    )


@pytest.mark.parametrize("name", ["install.ps1", "install.sh"])
def test_install_reports_install_sync_scheduler_and_paths(name: str) -> None:
    content = _script(name)

    # These are user-facing milestones, not implementation details of syncing.
    assert re.search(r"(?i)install(ed|ation|ing)", content)
    assert re.search(r"(?i)sync(ed|hroniz|ing)", content)
    assert re.search(r"(?i)(task scheduler|scheduled task|cron)", content)
    assert re.search(r"(?i)(workflow_autoupdate|\\\.cursor|/\.cursor)", content)


@pytest.mark.parametrize("name", ["install.ps1", "sync.ps1", "install.sh", "sync.sh"])
def test_updater_scripts_have_stage_aware_error_handling(name: str) -> None:
    content = _script(name)

    if name.endswith(".ps1"):
        assert re.search(r"(?i)\bcatch\b", content)
    else:
        assert re.search(r"(?m)^\s*trap\b", content)
    assert re.search(r"(?i)\bstage\b", content)
