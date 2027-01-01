extends StaticBody2D
## Last Signal — command_center console interactable (own copy, 2027-01-01).
##
## Absolute separation: this is command_center's own console logic; it
## shares nothing with the other rooms. Interactable interface (same
## duck-typed contract as the rest of the game): a node in the
## "interactable" group with interact_label, interact() and
## set_highlighted(bool). The console never touches the HUD: it emits
## `interacted` and the wiring (standalone) / level (reassembled)
## shows `message`, or runs the transmit flow when
## is_transmit_console is true.

signal interacted(console: Node2D)

var interact_label: String = "استفاده از کنسول"
var message: String = ""
var is_transmit_console: bool = false
var use_count: int = 0


func _ready() -> void:
	add_to_group("interactable")


func interact() -> void:
	use_count += 1
	interacted.emit(self)


func set_highlighted(highlighted: bool) -> void:
	var sprite: Sprite2D = get_node_or_null("Sprite2D")
	if sprite != null:
		sprite.modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE
