extends Control
## Last Signal — Main menu (Phase 9).
##
## The project's main scene (see project.godot). Start loads the game
## scene; Quit closes the game. The menu has its own AudioManager child
## (group "audio") so button clicks have sound here too.

@onready var start_button: Button = $StartButton
@onready var help_button: Button = $HelpButton
@onready var settings_button: Button = $SettingsButton
@onready var settings_screen: Control = $SettingsScreen
@onready var quit_button: Button = $QuitButton
@onready var help_screen: Control = $HelpScreen
@onready var audio: Node = $AudioManager


func _ready() -> void:
	settings_screen.apply_saved()
	start_button.pressed.connect(_on_start_pressed)
	help_button.pressed.connect(_on_help_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	start_button.grab_focus()
	audio.start_ambient()


func _on_start_pressed() -> void:
	audio.play("click")
	# NEW GAME, missions 1-2: Start begins the new game — the mission
	# controller in level_01 enables itself when this flag is set.
	MedbayMission.new_game_enabled = true
	# Fresh run, empty backpack: the Inventory autoload survives scene
	# changes, so without this a second Start kept the previous run's
	# chain items (med_key ... signal_key) and skipped every gate
	# (playtest 2027-01-02).
	var inv: Node = get_node_or_null("/root/Inventory")
	if inv != null:
		inv.call("clear")
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_help_pressed() -> void:
	audio.play("click")
	help_screen.show_help()


func _on_quit_pressed() -> void:
	audio.play("click")
	get_tree().quit()


func _on_settings_pressed() -> void:
	audio.play("click")
	settings_screen.show_settings()
