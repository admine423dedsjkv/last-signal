extends SceneTree
## Screenshot helper for the sci-fi health HUD (Telegram 1573):
## full / mid / low health in real gameplay.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://scripts/tests/shot_health_hud.gd
## Saves /tmp/health_full.png, /tmp/health_mid.png, /tmp/health_low.png.


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var hud: Node = get_first_node_in_group("hud")
	assert(hud != null, "HUD missing")
	# Combat forwards the real player_health every frame and the
	# corridor robot shoots the idle player, so drive health through
	# the combat copies themselves and freeze enemy fire via pause
	# of their processing is unnecessary if we set health each frame.
	var combats: Array = []
	_collect_combats(main, combats)
	for spec in [[100.0, "/tmp/health_full.png"],
			[52.0, "/tmp/health_mid.png"],
			[18.0, "/tmp/health_low.png"]]:
		for c in combats:
			c.set("player_health", spec[0])
			c.set_process(false)
			c.set_physics_process(false)
		hud.set_health(spec[0], 100.0)
		# Let the bar animation settle and the ECG trace draw.
		for i in 50:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(spec[1])
		print("saved ", spec[1])
	print("HEALTH HUD SHOTS DONE")
	quit(0)


func _collect_combats(node: Node, out: Array) -> void:
	if node.get("player_health") != null \
			and node.get("max_player_health") != null:
		out.append(node)
	for child in node.get_children():
		_collect_combats(child, out)
