extends StaticBody2D
## Last Signal — central_corridor interactable prop (own copy, 2027-01-01).
##
## Absolute separation: this room's own copy of the interactable
## interface (interact_label, interact(), set_highlighted(bool), the
## `interacted` signal and a Persian `message` the wiring shows on
## the HUD). It shares nothing with the other rooms' copies.

signal interacted(console: Node2D)

@export var interact_label: String = "بررسی"
@export var message: String = ""

var use_count: int = 0
var sprite: Sprite2D = null


func interact() -> void:
	use_count += 1
	interacted.emit(self)


func set_highlighted(highlighted: bool) -> void:
	if sprite != null:
		sprite.modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE
