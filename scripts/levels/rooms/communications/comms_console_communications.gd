## Last Signal — room-local interactable console for communications
## (furnished 2027-01-01). Absolute separation: this copy lives in
## the communications folder and shares no code with other rooms.
## Same interactable interface as the canonical console (group
## "interactable", interact_label, interact() emits `interacted`,
## set_highlighted); the room wiring shows `message` on the HUD.
extends StaticBody2D

signal interacted(console: Node2D)

@export var interact_label: String = "استفاده از کنسول"
@export var message: String = ""
@export var sprite_texture: Texture2D
@export var sprite_scale: float = 0.6

var use_count: int = 0
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("interactable")
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	_sprite.texture = sprite_texture
	_sprite.scale = Vector2.ONE * sprite_scale
	add_child(_sprite)


func interact() -> void:
	use_count += 1
	interacted.emit(self)


func set_highlighted(highlighted: bool) -> void:
	if _sprite != null:
		_sprite.modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE
