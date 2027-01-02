extends Node
## Last Signal — Inventory (Autoload), director instruction 2027-01-01
## (Telegram 1562): «یک قسمت هم باشه که وسایلی که توی بازی برمیداریم
## اونجا ذخیره بشه».
##
## Central backpack: every item the player picks up is stored here so
## it survives room changes (standalone rooms and the assembled
## level_01 alike) and death/respawn (difficulty rule: no progress
## loss). Room player copies keep their own dict for the HUD line and
## mirror add/remove into this autoload; story pickups (guide parts,
## keycard, medicine) add directly. The panel UI is created here so
## it exists in every scene without touching the shared HUD scene.

signal changed

const PanelScript := preload("res://scripts/ui/inventory_panel.gd")

## Item catalogue: Persian name, description and icon for the panel.
const CATALOG := {
	"energy_cell": {
		"name_fa": "سلول انرژی",
		"desc_fa": "سلول شارژشده؛ باتری رادار رو پر می‌کنه.",
		"icon": "res://assets/sprites/atlas-candidates/props/4129_energy_cell.png",
	},
	"battery": {
		"name_fa": "باتری",
		"desc_fa": "باتری قابل‌حمل سفینه.",
		"icon": "res://assets/sprites/engine_room/guide_part_battery.png",
	},
	"fuse": {
		"name_fa": "فیوز",
		"desc_fa": "فیوز یدکی تابلو برق؛ رادار جاش رو نشون می‌ده.",
		"icon": "res://assets/sprites/atlas-candidates/props/165_white_fuse.png",
	},
	"guide_battery": {
		"name_fa": "باتری ربات راهنما",
		"short_fa": "باتری راهنما",
		"desc_fa": "قطعهٔ ربات راهنما؛ کنار شارژرهای نیروگاه پیدا شد.",
		"icon": "res://assets/sprites/engine_room/guide_part_battery.png",
	},
	"guide_processor": {
		"name_fa": "پردازندهٔ ربات راهنما",
		"short_fa": "پردازنده",
		"desc_fa": "قطعهٔ ربات راهنما؛ نزدیک کنسول توربین پیدا شد.",
		"icon": "res://assets/sprites/engine_room/guide_part_processor.png",
	},
	"guide_servo": {
		"name_fa": "سرووی حرکتی ربات راهنما",
		"short_fa": "سرووی حرکتی",
		"desc_fa": "قطعهٔ ربات راهنما؛ کنار جعبه‌ابزارها پیدا شد.",
		"icon": "res://assets/sprites/engine_room/guide_part_servo.png",
	},
	"keycard": {
		"name_fa": "کارت دسترسی هسته",
		"short_fa": "کارت هسته",
		"desc_fa": "کارت گاوصندوق نمونه‌های آزمایشگاه؛ درِ محفظهٔ هسته رو باز می‌کنه.",
		"icon": "res://assets/sprites/lab/aicard.png",
	},
	"medicine": {
		"name_fa": "داروی ساخته‌شده",
		"short_fa": "دارو",
		"desc_fa": "دارویی که از روی نسخه ساختی و خوردی؛ تاری دید رو برطرف کرد.",
		"icon": "res://assets/sprites/lab/storage_pill_bottle_mutadone.png",
	},
	"med_key": {
		"name_fa": "کلید مغناطیسی پزشکی",
		"short_fa": "کلید پزشکی",
		"desc_fa": "کلید مغناطیسی بخش پزشکی؛ قفل کنسول برق نیروگاه را باز می‌کند.",
		"icon": "res://assets/sprites/lab/keycard_auth_wall_mounted_directional_east.png",
	},
	"power_fuse": {
		"name_fa": "فیوز قدرت",
		"short_fa": "فیوز قدرت",
		"desc_fa": "فیوز قدرت تابلو برق نیروگاه؛ میز اپتیک آزمایشگاه را روشن می‌کند.",
		"icon": "res://assets/sprites/atlas-candidates/props/4282_silver_fuse_lightning.png",
	},
	"antenna_code": {
		"name_fa": "کد آنتن",
		"short_fa": "کد آنتن",
		"desc_fa": "کد تنظیم آنتن از کمد خلبان؛ فرکانس مخابرات با آن تنظیم می‌شود.",
		"icon": "res://assets/sprites/communications/antenna_control.png",
	},
	"signal_key": {
		"name_fa": "کلید ارسال",
		"short_fa": "کلید ارسال",
		"desc_fa": "کلید ارسال سیگنال؛ کنسول ارسال کنترل مرکزی را فعال می‌کند.",
		"icon": "res://assets/sprites/atlas-candidates/props/2679_signal_beacon.png",
	},
}

var _items: Dictionary = {}
var _panel: CanvasLayer = null


func _ready() -> void:
	_panel = PanelScript.new()
	_panel.name = "InventoryPanel"
	add_child(_panel)


func add(item_id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	_items[item_id] = int(_items.get(item_id, 0)) + amount
	changed.emit()


func remove(item_id: String, amount: int = 1) -> void:
	var count: int = int(_items.get(item_id, 0)) - amount
	if count <= 0:
		_items.erase(item_id)
	else:
		_items[item_id] = count
	changed.emit()


func count(item_id: String) -> int:
	return int(_items.get(item_id, 0))


func has(item_id: String) -> bool:
	return count(item_id) > 0


func is_empty() -> bool:
	return _items.is_empty()


## Entries for the panel: [{id, name_fa, desc_fa, icon, count}].
func entries() -> Array:
	var out: Array = []
	for item_id in _items.keys():
		var meta: Dictionary = CATALOG.get(item_id, {})
		out.append({
			"id": item_id,
			"name_fa": str(meta.get("name_fa", item_id)),
			"short_fa": str(meta.get("short_fa", meta.get("name_fa", item_id))),
			"desc_fa": str(meta.get("desc_fa", "")),
			"icon": str(meta.get("icon", "")),
			"count": int(_items[item_id]),
		})
	return out


## Reset (tests / new game).
func clear() -> void:
	_items.clear()
	changed.emit()
