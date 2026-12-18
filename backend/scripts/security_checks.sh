#!/usr/bin/env bash
# Phase 6 automated secure-coding checks. Run from backend/.
set -euo pipefail
cd "$(dirname "$0")/.."

PYTHON="${PYTHON:-.venv/bin/python}"
if [[ ! -x "$PYTHON" ]]; then
  PYTHON=python3
fi

echo "== ruff (correctness on app/) =="
# Style/import debt is out of scope. Bandit covers security heuristics.
"$PYTHON" -m ruff check app --select E9,F821,F822,F823,F401

echo "== bandit =="
"$PYTHON" -m bandit -r app -c pyproject.toml -q

echo "== forbidden patterns =="
if command -v rg >/dev/null 2>&1; then
  if rg -n --glob '*.py' -e '\beval\s*\(' -e '\bexec\s*\(' app; then
    echo "eval/exec found in app/" >&2
    exit 1
  fi
else
  if grep -R -n -E 'eval\s*\(|exec\s*\(' app --include='*.py'; then
    echo "eval/exec found in app/" >&2
    exit 1
  fi
fi

echo "security checks passed"
