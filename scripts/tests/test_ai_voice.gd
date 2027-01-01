extends SceneTree
## Last Signal — AI robotic voice (Pokka) wiring tests.
## Director-approved voice (msg 1617) must actually play in game:
## streams load, one line at a time, per-line cooldown, final
## warning interrupts, AI bus (settings volume), and combat
## triggers fire (corridor first lock c01, low health c08).

const TestLib := preload("res://scripts/tests/test_lib.gd")
const AUDIO_SCRIPT := preload("res://scripts/audio/audio_manager.gd")
const CORRIDOR_PLAY := "res://scenes/levels/rooms/central_corridor/play_central_corridor.tscn"

var t = TestLib.new()


func _initialize() -> void:
	await run_tests()
	quit(t.report("test_ai_voice"))


func run_tests() -> void:
	t.begin("ai voice streams")
	var audio: Node = AUDIO_SCRIPT.new()
	root.add_child(audio)
	await physics_frame
	t.eq(audio.AI_VOICE_LINES.size(), 40, "40 AI lines registered")
	for line in audio.AI_VOICE_LINES.keys():
		t.truthy(audio.has_ai_voice(line), "stream exists: " + line)
		t.truthy(audio.ai_voice_text(line) != "", "subtitle text: " + line)
	t.truthy("حامل" in audio.ai_voice_text("d07_first_contact"),
		"AI calls player carrier")
	t.truthy("شصت‌وسه درصد" in audio.ai_voice_text("d24_control_63"),
		"control 63 line present")
	audio.set_ai_control_percent(63)
	t.eq(audio.ai_control_percent, 63, "control percent after power")
	t.falsy(audio.has_ai_voice("nope"), "unknown line rejected")
	t.truthy(AudioServer.get_bus_index("AI") >= 0, "AI bus exists")
	t.eq(audio._ai_voice_player.bus, "AI", "voice player on AI bus")

	t.begin("one at a time + cooldown + interrupt")
	t.truthy(audio.play_ai_voice("c01_carrier_seen"), "c01 starts")
	t.truthy(audio.ai_voice_playing(), "voice playing")
	t.falsy(audio.play_ai_voice("c02_stop"),
		"second line blocked while speaking")
	audio._ai_voice_player.stop()
	t.falsy(audio.play_ai_voice("c01_carrier_seen"),
		"same line in cooldown")
	t.truthy(audio.play_ai_voice("c02_stop"), "other line plays")
	t.truthy(audio.play_ai_voice("final_warning", true),
		"final warning interrupts")
	t.eq(audio.voice_lines_played,
		["c01_carrier_seen", "c02_stop", "final_warning"],
		"played log exact")
	audio.queue_free()
	await physics_frame

	t.begin("combat triggers in corridor")
	# The shipped game provides AudioManager (main scene); the
	# standalone corridor scene has none, so add one like main does.
	var corridor_audio: Node = AUDIO_SCRIPT.new()
	root.add_child(corridor_audio)
	var play: Node2D = load(CORRIDOR_PLAY).instantiate()
	root.add_child(play)
	for i in 10:
		await physics_frame
	var game_audio: Node = get_first_node_in_group("audio")
	t.exists(game_audio, "audio manager in corridor scene")
	var robots := get_nodes_in_group("central_corridor_patrol")
	var player: CharacterBody2D = get_first_node_in_group("player")
	if robots.size() == 1 and player != null and game_audio != null:
		var robot: CharacterBody2D = robots[0]
		player.global_position = robot.global_position + Vector2(120, 0)
		for i in 30:
			await physics_frame
		t.truthy(game_audio.voice_lines_played.has("c01_carrier_seen"),
			"first lock speaks c01")
		# Low health line via corridor combat system.
		var combat: Node = robot.combat
		game_audio._ai_voice_player.stop()
		combat.player_health = 35.0
		combat._invulnerable_left = 0.0
		player.global_position = combat.spawn_point() + Vector2(400, 0)
		combat.damage_player(8.0)
		t.truthy(game_audio.voice_lines_played.has("c08_low_health"),
			"crossing 30 HP speaks c08")
	play.queue_free()
