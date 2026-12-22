#!/usr/bin/env bash
# Last Signal — run every test suite with Godot 4.7.2.
# Usage: bash scripts/tests/run_all_tests.sh [godot-binary]
set -u
GODOT="${1:-godot}"
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
cd "$ROOT"

echo "== import pass (needed once after a fresh clone) =="
"$GODOT" --path . --import >/dev/null 2>&1 || true

fail=0
for suite in test_project_integrity test_core_systems test_runner; do
	echo "== $suite =="
	"$GODOT" --path . --script "res://scripts/tests/$suite.gd" 2>&1 | tail -25
	code=${PIPESTATUS[0]}
	[ "$code" -eq 0 ] || { echo "!! $suite exited $code"; fail=1; }
done
exit "$fail"
