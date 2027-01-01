extends StaticBody2D
## Last Signal — engine_room interactable console (own copy, 2027-01-01).
##
## Absolute separation: engine_room's own console logic, mirroring the
## shared console interface (group "interactable", interact_label,
## interact(), set_highlighted(bool), `interacted` signal, `message`)
## without referencing any other room or shared interaction script.
## The room wiring connects `interacted` and shows `message` on the HUD.

signal interacted(console: Node2D)

@export var interact_label: String = "استفاده از کنسول"
@export var message: String = ""
@export var is_transmit_console: bool = false

var use_count: int = 0
var _sprite: Sprite2D = null


func setup(texture: Texture2D, sprite_scale: float, cell: float) -> void:
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	_sprite.texture = texture
	_sprite.scale = Vector2.ONE * sprite_scale
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(cell, cell) * sprite_scale
	shape.shape = rect
	add_child(shape)


func interact() -> void:
	use_count += 1
	interacted.emit(self)


func set_highlighted(highlighted: bool) -> void:
	if _sprite != null:
		_sprite.modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE
