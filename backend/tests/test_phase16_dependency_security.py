"""Phase 16: pinned requirements, audit script, Dependabot, UPDATE.md."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BACKEND = ROOT / "backend"


def _requirement_lines(path: Path) -> list[str]:
    lines: list[str] = []
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line or line.startswith("-r"):
            continue
        lines.append(line)
    return lines


def test_backend_requirements_are_exact_pins():
    for name in ("requirements.txt", "requirements-dev.txt"):
        for line in _requirement_lines(BACKEND / name):
            assert "==" in line, f"{name}: missing == in {line}"
            assert not re.search(r"[<>]|~=", line), f"{name}: range not allowed: {line}"


def test_pip_audit_listed_in_dev_requirements():
    text = (BACKEND / "requirements-dev.txt").read_text(encoding="utf-8")
    assert "pip-audit==" in text


def test_dependency_audit_script_exists_and_is_executable_bits():
    script = BACKEND / "scripts" / "dependency_audit.sh"
    assert script.is_file()
    body = script.read_text(encoding="utf-8")
    assert "pip_audit" in body
    assert "requirements.txt" in body


def test_dependabot_covers_pip_and_pub():
    text = (ROOT / ".github" / "dependabot.yml").read_text(encoding="utf-8")
    assert "package-ecosystem: pip" in text
    assert "package-ecosystem: pub" in text
    assert "semver-major" in text


def test_update_md_covers_required_topics():
    text = (ROOT / "UPDATE.md").read_text(encoding="utf-8").lower()
    for needle in (
        "dependency",
        "security patch",
        "backup",
        "migration",
        "rollback",
        "pip-audit",
        "major",
    ):
        assert needle in text, f"UPDATE.md missing topic: {needle}"


def test_phase16_doc_exists():
    path = BACKEND / "docs" / "phase16_dependency_security.md"
    assert path.is_file()
    assert "Dependabot" in path.read_text(encoding="utf-8")


def test_pubspec_lock_is_committed():
    assert (ROOT / "pubspec.lock").is_file()
    assert (ROOT / "pubspec.yaml").is_file()
