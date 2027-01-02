#!/usr/bin/env bash
# Last Signal — run every independent test suite with Godot 4.7.2.
# Usage: bash scripts/tests/run_all_tests.sh [godot-binary]
#
# 2026-12-22 rewrite/retire pass: the legacy suite test_runner.gd was
# trimmed from 117 tests to the 55 that still describe the shipped game.
# 17 rewrites live in test_level_current.gd and 45 retired tests are
# archived (with reasons) under scripts/tests/retired/ — that folder is
# documentation and is never run from here.
#
# Needs a display: the suites instantiate real scenes, so run them under
# Xvfb (DISPLAY=:99) or a desktop session, not with --headless.
set -u
GODOT="${1:-godot}"
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
cd "$ROOT"

SUITES=(
	test_project_integrity
	test_core_systems
	test_level_current
	test_runner
	test_orion_rooms
	test_rooms_lab
	test_rooms_medbay
	test_lab_block
	test_lab_puzzles
	test_medbay_clinic
	test_medbay_missions
	verify_medbay_missions
	test_guide_rooms
	test_combat
	test_anim_multidir
	test_eight_direction
	test_sprites
	test_central_corridor_props
	test_central_corridor_patrol
	test_enemy_difficulty
	test_room_patrols
	test_ai_voice
	test_command_center_props
	test_communications_props
	test_engine_room_props
	test_engine_room_guide
	test_persian_ui
	test_pilot_cabin_props
	test_team_docs
	test_unified_game
	test_health_hud
	test_inventory
	test_puzzles_fullscreen
	retired/test_retired_manifest
)

echo "== import pass (needed once after a fresh clone) =="
"$GODOT" --path . --import >/dev/null 2>&1 || true

fail=0
results=()
for suite in "${SUITES[@]}"; do
	echo "== $suite =="
	"$GODOT" --path . --script "res://scripts/tests/$suite.gd" 2>&1 | tail -25
	code=${PIPESTATUS[0]}
	results+=("$suite exit=$code")
	[ "$code" -eq 0 ] || { echo "!! $suite exited $code"; fail=1; }
done

echo "== summary =="
for r in "${results[@]}"; do
	echo "  $r"
done
exit "$fail"
