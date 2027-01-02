extends CanvasLayer
## Last Signal — Pause menu (Phase 9).
##
## process_mode is ALWAYS (set in the scene) so this node keeps running
## while the tree is paused: Esc toggles the pause, and the buttons stay
## clickable. The toggle is polled in _process (is_action_just_pressed)
## rather than _unhandled_input, so it also works with synthetic input.
## The pause menu lives in the main scene, hidden until needed.

@onready var resume_button: Button = $Panel/ResumeButton
@onready var restart_button: Button = $Panel/RestartButton
@onready var help_button: Button = $Panel/HelpButton
@onready var menu_button: Button = $Panel/MenuButton
@onready var help_screen: Control = $HelpScreen


func _ready() -> void:
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	help_button.pressed.connect(_on_help_pressed)
	menu_button.pressed.connect(_on_menu_pressed)


## Was a modal panel visible on the previous frame? A panel closes
## ITSELF in _unhandled_key_input, which runs before this _process
## poll on the same Esc press — so checking only current visibility
## sees "no panel" and pause opens anyway (playtest 2027-01-02,
## real Esc on the destiny board / puzzle panels). Remembering last
## frame's visibility makes that same press belong to the panel;
## a fresh Esc a frame later still pauses.
var _modal_was_visible := false


func _process(_delta: float) -> void:
	var modal_now := false
	for panel in get_tree().get_nodes_in_group("modal_panel"):
		if panel is CanvasItem and (panel as CanvasItem).visible:
			modal_now = true
			break
	var modal_was_visible := _modal_was_visible
	_modal_was_visible = modal_now
	if Input.is_action_just_pressed("pause"):
		# Esc belongs to an open modal panel (destiny board / puzzle
		# panel): it closes the panel itself; pause must not also
		# open on the same press (playtest fix 2027-01-01, real-key
		# ordering fixed 2027-01-02 via _modal_was_visible).
		if modal_now or modal_was_visible:
			return
		# Esc closes the help overlay first; only a second Esc resumes.
		if help_screen.is_help_visible():
			_play_click()
			help_screen.hide_help()
			return
		# Bugfix (review 2026-11-12): when the win screen is up the tree
		# is already paused by it. Without this guard, Esc here would
		# "resume" — unpausing the game behind the MISSION COMPLETE
		# screen, where the robot could catch the player mid-celebration.
		var win: CanvasLayer = get_tree().get_first_node_in_group("win")
		if win != null and win.visible:
			return
		if get_tree().paused:
			_on_resume_pressed()
		else:
			show_pause()


func show_pause() -> void:
	get_tree().paused = true
	visible = true
	resume_button.grab_focus()


func hide_pause() -> void:
	get_tree().paused = false
	visible = false


func _play_click() -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play("click")


func _on_resume_pressed() -> void:
	_play_click()
	hide_pause()


func _on_restart_pressed() -> void:
	_play_click()
	get_tree().paused = false
	# Restart is a fresh run: the Inventory autoload survives the
	# scene reload, so clear it or the item chain stays pre-solved
	# (playtest 2027-01-02; same fix as main-menu Start).
	var inv: Node = get_node_or_null("/root/Inventory")
	if inv != null:
		inv.call("clear")
	get_tree().reload_current_scene()


func _on_help_pressed() -> void:
	_play_click()
	help_screen.show_help()


func _on_menu_pressed() -> void:
	_play_click()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
