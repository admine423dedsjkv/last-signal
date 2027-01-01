extends Node2D
## Last Signal — engine_room guide-robot parts puzzle (own copy,
## 2027-01-01, director instruction Telegram 1531).
##
## The guide robot is found powered down in the engine room (the
## second room after medical). Its three parts are scattered among
## the engineering props; collecting all three lets the player
## assemble and activate it by interacting with the body. Built
## UNCONDITIONALLY by engine_room.gd (dual sync: standalone play and
## the reassembled level_01, whose flatten step reparents room
## children — the robot reference handed in here stays valid).
##
## Part sprites extracted from the SPLURT library with
## tools/extract_dmi.py: battery = obj/machines/cell_charger.dmi
## 'hcell', processor = obj/devices/circuitry_n_data.dmi 'cpu',
## servo = obj/devices/stock_parts.dmi 'micro_servo'.

const PickupScript := preload(
	"res://scripts/levels/rooms/engine_room/guide_part_pickup_engine_room.gd")
const MAP_SCALE := 3.0

## Positions are IMAGE px (world = image x MAP_SCALE), next to the
## prop each part belongs with: battery by the south cell chargers,
## processor by the turbine console / supermatter containment, servo
## by the west toolboxes. Clear of spawn (829, 509) and the doorway.
const PARTS := [
	{
		"key": "battery",
		"name_fa": "باتری ربات راهنما",
		"texture": "res://assets/sprites/engine_room/guide_part_battery.png",
		"pos": Vector2(832, 558),
		"found_fa": "باتری ربات راهنما رو کنار شارژرها پیدا کردی.",
	},
	{
		"key": "processor",
		"name_fa": "پردازندهٔ ربات راهنما",
		"texture": "res://assets/sprites/engine_room/guide_part_processor.png",
		"pos": Vector2(866, 462),
		"found_fa": "پردازندهٔ ربات راهنما رو نزدیک کنسول توربین پیدا کردی.",
	},
	{
		"key": "servo",
		"name_fa": "سرووی حرکتی ربات راهنما",
		"texture": "res://assets/sprites/engine_room/guide_part_servo.png",
		"pos": Vector2(770, 540),
		"found_fa": "سرووی حرکتی ربات راهنما رو کنار جعبه‌ابزارها پیدا کردی.",
	},
]

var parts_found: int = 0
var _robot: Node = null
var _pickups: Array = []


## Build the three pickups and bind them to the robot body.
func setup(robot: Node) -> void:
	_robot = robot
	for part in PARTS:
		var pickup: Node2D = PickupScript.new()
		pickup.name = "GuidePart_%s" % part["key"]
		pickup.position = (part["pos"] as Vector2) * MAP_SCALE
		pickup.call("setup", part["key"], part["name_fa"], load(part["texture"]))
		pickup.part_collected.connect(_on_part_collected)
		add_child(pickup)
		_pickups.append(pickup)
	if _robot != null and _robot.has_method("set_parts_found"):
		_robot.set("parts_needed", PARTS.size())
		_robot.call("set_parts_found", parts_found)


func pickups() -> Array:
	return _pickups


func is_complete() -> bool:
	return parts_found >= PARTS.size()


static func _fa_digit(n: int) -> String:
	return "۰۱۲۳۴۵۶۷۸۹"[n] if n >= 0 and n <= 9 else str(n)


func _on_part_collected(part: Node2D) -> void:
	parts_found += 1
	get_node("/root/Inventory").add("guide_" + str(part.get("part_key")), 1)
	var found_fa := ""
	for entry in PARTS:
		if entry["key"] == part.get("part_key"):
			found_fa = str(entry["found_fa"])
	if is_complete():
		part.set("message",
			"%s هر سه قطعه کامل شد (%s از %s)؛ برگرد پیش بدن ربات راهنما و با E مونتاژ و فعالش کن." % [
				found_fa, _fa_digit(parts_found), _fa_digit(PARTS.size())])
	else:
		part.set("message",
			"%s قطعات ربات راهنما: %s از %s. بقیه رو هم توی نیروگاه پیدا کن." % [
				found_fa, _fa_digit(parts_found), _fa_digit(PARTS.size())])
	if _robot != null and _robot.has_method("set_parts_found"):
		_robot.call("set_parts_found", parts_found)
