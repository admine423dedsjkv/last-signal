extends Node2D
## Last Signal — engine_room guide-robot part pickup (own copy,
## 2027-01-01). One of the three scattered parts (battery, processor,
## servo) of the powered-down guide robot. Standard interactable
## interface (group "interactable", interact_label, interact(),
## set_highlighted(bool)); on pickup it emits part_collected first so
## the room's puzzle copy can set the feedback `message`, then
## interacted so the wiring shows that message on the HUD.

signal part_collected(part: Node2D)
signal interacted(part: Node2D)

var part_key: String = ""
var part_name_fa: String = ""
var interact_label: String = "برداشتن قطعه"
var message: String = ""
var collected: bool = false

var _sprite: Sprite2D = null
var _bob_time: float = 0.0


func setup(key: String, name_fa: String, texture: Texture2D) -> void:
	part_key = key
	part_name_fa = name_fa
	interact_label = "برداشتن " + name_fa
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	_sprite.texture = texture
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * 1.2
	add_child(_sprite)


func _ready() -> void:
	add_to_group("interactable")


func _process(delta: float) -> void:
	if collected:
		return
	_bob_time += delta
	if _sprite != null:
		_sprite.position.y = sin(_bob_time * 2.6) * 2.0
	queue_redraw()


## Soft cyan ring so the small part reads as a pickup, not clutter.
func _draw() -> void:
	if collected:
		return
	var pulse := 0.5 + 0.25 * sin(_bob_time * 3.0)
	var points := PackedVector2Array()
	for i in 33:
		var a := TAU * float(i) / 32.0
		points.append(Vector2(cos(a) * 17.0, 10.0 + sin(a) * 6.0))
	draw_polyline(points, Color(0.25, 0.85, 1.0, pulse), 2.0, true)


func interact() -> void:
	if collected:
		return
	collected = true
	remove_from_group("interactable")
	visible = false
	part_collected.emit(self)
	interacted.emit(self)


func set_highlighted(highlighted: bool) -> void:
	if _sprite != null:
		_sprite.modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE
