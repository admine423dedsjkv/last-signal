extends StaticBody2D
## Last Signal — pilot_cabin prop interactable (2027-01-01).
##
## This room's own copy of the interactable interface (absolute room
## separation): group "interactable" + interact_label / message /
## interact() emitting `interacted` / set_highlighted(bool), mirroring
## scripts/interaction/console.gd. The wiring (standalone copy and
## the reassembly level's) connects `interacted` and shows `message`
## on the HUD. Built by pilot_cabin.gd from pilot_props_data; the
## builder adds the Sprite2D child and the collision shape.

signal interacted(node: Node2D)

@export var interact_label: String = "استفاده"
@export var message: String = ""

var use_count: int = 0


func _ready() -> void:
	add_to_group("interactable")


func interact() -> void:
	use_count += 1
	interacted.emit(self)


func set_highlighted(highlighted: bool) -> void:
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		sprite.modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE
