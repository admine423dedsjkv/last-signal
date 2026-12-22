# Retired tests — ledger (2026-12-22)

The legacy suite `scripts/tests/test_runner.gd` was written for the
pre-Orion `level_01` (consoles, towers, breaker/wire/fuse puzzles, hidden
caches, `SecurityRobot` / `ScannerRobot` patrols, the `Level01Enemy` FSM,
crate navigation). With the room-based architecture those tests produced
**89 assertion failures** (47 tests failed outright, 15 more logged inner
failures) — measured on both this build and upstream `main`
`a3fe16b0`, so they were the project's own drift, not a fork regression.

On 2026-12-22 the 117-test suite was split:

| outcome | count |
| --- | --- |
| rewritten against the current architecture | 17 |
| retired (this file) | 45 |
| kept unchanged (still describe the shipped game) | 55 |

Nothing was deleted silently: the original code of every retired test is
frozen in `scripts/tests/retired/test_legacy_level_suite.gd`, and
`scripts/tests/retired/test_retired_manifest.gd` fails if a retired name
ever reappears in an active suite or disappears from the archive.

## Rewritten (now in `scripts/tests/test_level_current.gd`)

- `test_player_scene_loads`
- `test_player_walk_up`
- `test_player_walk_down`
- `test_player_walk_left`
- `test_player_walk_right`
- `test_player_idle_preserves_facing`
- `test_player_diagonal_turns_diagonally`
- `test_player_animation_stops_at_wall`
- `test_player_stack_complete`
- `test_walk_bob_and_camera_lookahead`
- `test_interactables_present`
- `test_hud_prompt`
- `test_areas_reachable_by_walking`
- `test_area_medical_entry`
- `test_environment_props_exist`
- `test_medical_floor_uses_medical_atlas`
- `test_medical_props_exist`

Those cover the shipped level (`main.tscn` -> `level_01.tscn`: areas,
doors, guide-robot dialogue, medbay/lab blocks, combat robots, hull), the
room-based reference `level_01_reassembled.tscn` (sprite-stack player,
camera limits, merged walls) and the standalone `play_*.tscn` launchers.

## Retired (45)

Failures signature = the assertion labels the test produced before the
rewrite. Replacement = the active suite that covers the same concern now,
or `none` when the behaviour/prop was intentionally dropped.

| retired test | failure signature | why it cannot be revived | replacement |
| --- | --- | --- | --- |
| `test_area_entry_shows_hint` | Area-entry stage hint | The old stage-hint flow was driven by the removed console/transmission progression; the Orion level keeps the standing hint hidden by design and the room missions own objectives now. | test_rooms_lab, test_rooms_medbay, test_medbay_missions |
| `test_breaker_correct_order_solves` | Breaker puzzle solved | The breaker/console puzzle row no longer exists in level_01; the equivalent solved-state logic lives in the lab rooms. | test_lab_puzzles, test_rooms_lab |
| `test_breaker_wrong_order_resets` | Breaker wrong order resets | Same removed breaker puzzle; wrong-order reset is covered in the room clones. | test_lab_puzzles |
| `test_console_interact` | Console interactable | level_01 no longer has its 6 consoles (its only interactable is the guide robot). Consoles live per room. | test_guide_rooms, test_level_current, test_rooms_lab |
| `test_enemy_chases_when_player_visible` | Level01Enemy chase | The old Level01Enemy FSM (hidden-object/patrol AI) is gone; robots are spawned as combat robots (CombatSystem + CombatBrain). | test_combat, test_core_systems |
| `test_enemy_does_not_see_through_walls` | Enemy LOS through walls | Line-of-sight is now CombatBrain's job on the combat robots, not the removed FSM. | test_combat, test_core_systems |
| `test_enemy_investigates_pulse` | Enemy investigates radar pulse | Radar-pulse-driven investigation belonged to the removed FSM; RadarPulse is unit-tested and combat robots do not use it. | test_core_systems (RadarPulse), test_combat |
| `test_enemy_loses_player` | Enemy loses the player | Removed FSM state machine; combat robots use the current chase/lose logic. | test_combat |
| `test_enemy_navigates_around_crate` | Crate navigation | The Orion level has no crates and no grid navigation at all; the behaviour was intentionally dropped. | none (behaviour dropped) |
| `test_enemy_path_avoids_crate` | Path avoids crate | No navigation grid / crates in the current level. | none (behaviour dropped) |
| `test_enemy_path_through_doorway` | Path through doorway | No navigation grid: robots move with collision against the walls and the automatic doors. | test_combat, test_orion_rooms |
| `test_enemy_patrols` | Enemy patrols its route | Patrol routes of the removed FSM no longer exist; robots are placed at 5 combat spots and chase instead of patrol. | test_combat, test_level_current |
| `test_full_playthrough` | Full playthrough to the win screen | The old win-by-transmission playthrough is gone; the current end-state is per-room mission completion. | test_medbay_missions, verify_medbay_missions |
| `test_fuse_box_needs_fuse` | Fuse box needs a fuse | Removed fuse-box puzzle. | test_lab_puzzles |
| `test_fuse_box_solves_with_fuse` | Fuse box solves with a fuse | Removed fuse-box puzzle. | test_lab_puzzles |
| `test_fuse_pickup_collects` | Fuse pickup | Pickups were part of the removed puzzle chain. | none (content removed) |
| `test_hidden_objects_start_hidden` | 3 hidden caches start hidden | The hidden caches (energy cell / battery / fuse) are not in the level any more; radar reveal has no target. | test_core_systems (RadarPulse) |
| `test_hidden_pickup_collects` | Hidden pickup collectible | Same removed hidden caches. | none (content removed) |
| `test_hud_battery_and_inventory` | HUD battery + inventory readouts | The HUD no longer draws puzzle inventory rows (it shows prompt/objective/stage fields), and the level has no collectibles; battery is a player property, still tested. | test_battery_drains, test_hud_radar_status (kept in test_runner) |
| `test_hud_objective` | HUD objective progress | Objective text is owned by the per-room missions now. | test_medbay_missions, test_rooms_lab, test_core_systems (Mission) |
| `test_hud_puzzle_counter` | HUD puzzle counter x/3 | The lab puzzle counter moved into the lab rooms, so the level-wide counter string is gone. | test_lab_puzzles, test_rooms_lab |
| `test_hud_stage_hint` | HUD stage hint text | The stage progression that fed this hint is no longer driven by the (removed) console/transmit flow. | test_rooms_lab, test_medbay_missions |
| `test_medical_doorways_stay_open` | Medical doorway stays open | The clinic block now builds MedbayClinicWalls plus the room door system instead of named doorway props. | test_medbay_clinic, test_rooms_medbay, test_level_current |
| `test_medical_fuse_texture` | Medical fuse texture | The fuse prop texture only existed for the removed fuse puzzle. | test_lab_puzzles, test_level_current (medbay prop textures) |
| `test_minimap_enemies_revealed_by_pulse` | Minimap shows pulse-revealed enemies | Pulse-revealed enemies are not part of the current minimap scope; the robot set changed with the combat system. | test_combat, test_minimap_* (kept in test_runner) |
| `test_minimap_hidden_objects_only_when_revealed` | Minimap hidden objects when revealed | The hidden objects it tracked are gone. | none (content removed) |
| `test_minimap_tower_states` | Minimap tower states | The towers are gone from the level. | test_lab_puzzles (puzzle state lives in rooms) |
| `test_mission_objectives_advance` | Mission objectives advance (fuse/transmit) | The old level-level objective list is gone; each room runs its own mission. | test_medbay_missions, test_core_systems (Mission), kept test_mission_stage_accessor |
| `test_one_robot_per_area` | One robot per area | The one-patroller-per-area design was replaced by the 5 combat robots of ENEMY_SPOTS plus the guide robot. | test_combat, test_guide_rooms, test_level_current |
| `test_player_caught_respawn` | Caught by an enemy respawns the player | Catching is handled by the combat system now (stun/catch), not by the removed FSM hard respawn. | test_combat, test_pulse_stuns_robot_two_seconds (retired) + kept test_battery_reserve_prevents_softlock |
| `test_pulse_reveals_near_hidden` | Radar pulse reveals nearby hidden objects | Radar reveal targets are gone from the level; the pulse itself is unit-tested. | test_core_systems (RadarPulse) |
| `test_pulse_stun_only_in_range` | Pulse stuns only in range | Stun range handling moved into the combat system. | test_combat, test_core_systems |
| `test_pulse_stuns_robot_two_seconds` | Pulse stun lasts two seconds | Same moved stun logic. | test_combat |
| `test_radar_blocked_by_crate` | Radar blocked by a crate | Crates are gone; occlusion by crate walls no longer exists (the room alcove-wall variant still passes). | kept test_radar_blocked_by_alcove_wall |
| `test_robots_patrol_own_area` | Robots patrol their own area | Patrol behaviour of the removed FSM; current robots are combat robots and the guide robot is stationary. | test_combat, test_guide_rooms |
| `test_scanner_chases_visible_player` | ScannerRobot chases | ScannerRobot is not instanced anywhere any more (its script is kept but unused); scanner posts were replaced by the guide robot. | test_guide_rooms |
| `test_scanner_returns_to_post` | ScannerRobot returns to post | Same unused scanner robot. | test_guide_rooms |
| `test_scanner_stays_at_post_and_scans` | ScannerRobot stays at post | Same unused scanner robot; the level's named robot is the guide robot. | test_guide_rooms, test_level_current |
| `test_tower_activates_after_puzzle` | Tower activates after a puzzle | The towers are gone from level_01. | test_lab_puzzles |
| `test_tower_blocked_without_power` | Tower blocked without power | Same removed towers. | test_lab_puzzles |
| `test_transmission_completes_mission` | Transmission completes the mission | The transmit console was removed; completion is per-room now. | test_medbay_missions, verify_medbay_missions |
| `test_visible_pickup_collects` | Visible pickup collectible | Collectibles were removed with the puzzle chain. | none (content removed) |
| `test_win_screen_blocks_pause` | Win screen blocks pause | The win screen is now reached through room mission completion instead of the removed transmit console; the level-level trigger is gone. | test_medbay_missions, verify_medbay_missions |
| `test_win_screen_shows` | Win screen shows | Same: the old level-level win trigger was removed; the WinScreen node itself is still there (test_level_current asserts its presence). | test_medbay_missions, test_level_current |
| `test_wire_panel_solves` | Wire panel solved | The wire panel was removed from the level. | test_lab_puzzles |

## Active suites for the replaced areas

```
test_level_current.gd     shipped level + room architecture (the 17 rewrites)
test_rooms_lab.gd / test_rooms_medbay.gd / test_orion_rooms.gd
test_lab_block.gd / test_lab_puzzles.gd / test_medbay_clinic.gd
test_medbay_missions.gd / verify_medbay_missions.gd
test_combat.gd / test_guide_rooms.gd / test_core_systems.gd
```
