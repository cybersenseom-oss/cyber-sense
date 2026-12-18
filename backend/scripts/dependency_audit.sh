#!/usr/bin/env bash
# Phase 16 — dependency pins + pip-audit. Run from backend/ or via this script path.
set -euo pipefail
cd "$(dirname "$0")/.."

PYTHON="${PYTHON:-.venv/bin/python}"
if [[ ! -x "$PYTHON" ]]; then
  PYTHON=python3
fi

echo "== pin check (requirements*.txt must use ==) =="
for file in requirements.txt requirements-dev.txt; do
  while IFS= read -r raw || [[ -n "$raw" ]]; do
    line="${raw%%#*}"
    line="$(echo "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    [[ -z "$line" || "$line" == -r* ]] && continue
    if [[ "$line" != *==* ]]; then
      echo "Missing == pin in $file: $raw" >&2
      exit 1
    fi
    if [[ "$line" == *">"* || "$line" == *"<"* || "$line" == *"~="* ]]; then
      echo "Range pin not allowed in $file: $raw" >&2
      exit 1
    fi
  done < "$file"
done

echo "== pip-audit (runtime requirements.txt) =="
# Audit declared runtime pins only. Dev tooling (pip-audit itself) can pull
# unrelated transitive advisories; track those separately in UPDATE.md.
set +e
"$PYTHON" -m pip_audit -r requirements.txt
status=$?
set -e

if [[ "$status" -ne 0 ]]; then
  echo "pip-audit reported findings (exit $status)." >&2
  echo "See backend/docs/phase16_dependency_security.md for known backlog." >&2
  exit "$status"
fi

echo "dependency audit passed"
