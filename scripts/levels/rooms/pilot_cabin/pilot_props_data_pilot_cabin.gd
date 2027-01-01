extends RefCounted
## Last Signal — pilot_cabin (کابین خلبان) furniture data (2027-01-01).
##
## Absolute separation: this file belongs to pilot_cabin only. Sprites
## were extracted from the SPLURT asset library (assets/splurt/,
## AGPL-3.0; see assets/splurt/README.md) with tools/extract_dmi.py
## into assets/sprites/pilot_cabin/; the source .dmi + icon_state of
## every sprite is noted next to its entry below (attribution).
## Positions are IMAGE px (1280x720 map space, like
## ship_map_data_pilot_cabin.gd); the room script multiplies by
## MAP_SCALE (3.0) at build. Sprite scale 0.6, same as the medbay
## clinic props, so one 32px tile is 19.2 world px (6.4 image px).
## Layout: cockpit consoles + seats along the north wall, rest
## corner (locker / suit / beds) west, desk south, storage crates
## south-east, rug centre-south. Spawn (176, 353) and the east
## doorway (279, 345) and the path between them stay clear.

const PROP_SCALE := 0.6
const CELL := 32

## key, Persian name, texture, position (image px), solid, and for
## interactables: label + message shown by the wiring on interact.
const PROPS := [
	# --- Cockpit row, north wall ---
	# modular_console.dmi 'console' base + 'command' screen overlay
	{"key": "command_console", "name": "کنسول فرماندهی",
		"texture": "res://assets/sprites/pilot_cabin/command_console.png",
		"pos": Vector2(178, 282), "solid": true},
	# modular_console.dmi 'console' base + 'shuttle' screen overlay
	{"key": "flight_console", "name": "کنسول پرواز",
		"texture": "res://assets/sprites/pilot_cabin/flight_console.png",
		"pos": Vector2(186, 282), "solid": true,
		"label": "بررسی کنسول پرواز",
		"message": "کنسول پرواز خاموش است. مسیر آخرین پرواز هنوز روی صفحه مانده: نزدیک‌شدن ORION به ناهنجاری، بدون مقصد برگشت."},
	# modular_console.dmi 'console' base + 'cameras' screen overlay
	{"key": "nav_console", "name": "کنسول ناوبری و دوربین‌ها",
		"texture": "res://assets/sprites/pilot_cabin/nav_console.png",
		"pos": Vector2(194, 282), "solid": true},
	# chairs.dmi 'officechair_dark' dir 1 (facing the consoles)
	{"key": "pilot_chair", "name": "صندلی خلبان",
		"texture": "res://assets/sprites/pilot_cabin/pilot_chair.png",
		"pos": Vector2(186, 291), "solid": false},
	# chairs.dmi 'officechair_white' dir 1
	{"key": "copilot_chair", "name": "صندلی کمک‌خلبان",
		"texture": "res://assets/sprites/pilot_cabin/desk_chair.png",
		"pos": Vector2(194, 291), "solid": false},
	# machines/minimap_table.dmi 'idle' (64x32)
	{"key": "minimap_table", "name": "میز نقشهٔ ایستگاه",
		"texture": "res://assets/sprites/pilot_cabin/minimap_table.png",
		"pos": Vector2(222, 284), "solid": true},
	# poster.dmi 'space_cola' (wall decor)
	{"key": "poster", "name": "پوستر",
		"texture": "res://assets/sprites/pilot_cabin/poster.png",
		"pos": Vector2(158, 282), "solid": false},
	# fluff/flora/plants.dmi 'plant-01'
	{"key": "plant_north", "name": "گلدان",
		"texture": "res://assets/sprites/pilot_cabin/plant.png",
		"pos": Vector2(248, 282), "solid": true},
	# wallmounts.dmi 'extinguisher' (wall decor, east wall)
	{"key": "extinguisher", "name": "کپسول آتش‌نشانی",
		"texture": "res://assets/sprites/pilot_cabin/extinguisher.png",
		"pos": Vector2(262, 300), "solid": false},
	# --- Rest corner, west ---
	# storage/closet.dmi 'generic' (32x48)
	{"key": "locker", "name": "کمد شخصی خلبان",
		"texture": "res://assets/sprites/pilot_cabin/locker.png",
		"pos": Vector2(104, 300), "solid": true,
		"label": "باز کردن کمد شخصی",
		"message": "کمد شخصی خلبان: لباس پرواز، دفترچه و عکسی از زمین. همه‌چیز مرتب است؛ انگار صاحبش همین حالا برمی‌گردد. ولی خدمه ناپدید شده‌اند."},
	# clothing/suits/spacesuit.dmi 'space'
	{"key": "spacesuit", "name": "لباس فضایی",
		"texture": "res://assets/sprites/pilot_cabin/spacesuit.png",
		"pos": Vector2(112, 300), "solid": true},
	# clothing/head/helmet.dmi 'helmet-flight'
	{"key": "helmet", "name": "کلاه پرواز",
		"texture": "res://assets/sprites/pilot_cabin/helmet.png",
		"pos": Vector2(120, 300), "solid": false},
	# bed.dmi 'bed' x2 (bunk pair)
	{"key": "bed_upper", "name": "تخت استراحت",
		"texture": "res://assets/sprites/pilot_cabin/bed.png",
		"pos": Vector2(106, 326), "solid": true},
	{"key": "bed_lower", "name": "تخت استراحت",
		"texture": "res://assets/sprites/pilot_cabin/bed.png",
		"pos": Vector2(106, 334), "solid": true},
	# --- Desk, south ---
	# smooth_structures/fancy_table.dmi 'fancy_table-0' x3 (desk run)
	{"key": "desk_west", "name": "میز کار",
		"texture": "res://assets/sprites/pilot_cabin/desk.png",
		"pos": Vector2(164, 414), "solid": true},
	{"key": "desk_mid", "name": "میز کار",
		"texture": "res://assets/sprites/pilot_cabin/desk.png",
		"pos": Vector2(171, 414), "solid": true},
	{"key": "desk_east", "name": "میز کار",
		"texture": "res://assets/sprites/pilot_cabin/desk.png",
		"pos": Vector2(178, 414), "solid": true},
	# chairs.dmi 'officechair_white' dir 1 (at the desk)
	{"key": "desk_chair", "name": "صندلی میز کار",
		"texture": "res://assets/sprites/pilot_cabin/desk_chair.png",
		"pos": Vector2(171, 406), "solid": false},
	# fluff/flora/plants.dmi 'plant-01'
	{"key": "plant_south", "name": "گلدان",
		"texture": "res://assets/sprites/pilot_cabin/plant.png",
		"pos": Vector2(150, 414), "solid": true},
	# --- Storage crates, south-east ---
	# storage/crates.dmi 'crate' (32x48) x3
	{"key": "crate_north", "name": "جعبهٔ تجهیزات",
		"texture": "res://assets/sprites/pilot_cabin/crate.png",
		"pos": Vector2(252, 400), "solid": true},
	{"key": "crate_south", "name": "جعبهٔ تجهیزات",
		"texture": "res://assets/sprites/pilot_cabin/crate.png",
		"pos": Vector2(252, 408), "solid": true},
	{"key": "crate_west", "name": "جعبهٔ تجهیزات",
		"texture": "res://assets/sprites/pilot_cabin/crate.png",
		"pos": Vector2(244, 408), "solid": true},
	# --- Rug, centre-south (decor, under everything) ---
	# turf/floors/carpet.dmi 'carpet-0' x6
	{"key": "rug_0", "name": "فرش",
		"texture": "res://assets/sprites/pilot_cabin/carpet.png",
		"pos": Vector2(176, 366), "solid": false, "z": -2},
	{"key": "rug_1", "name": "فرش",
		"texture": "res://assets/sprites/pilot_cabin/carpet.png",
		"pos": Vector2(182.4, 366), "solid": false, "z": -2},
	{"key": "rug_2", "name": "فرش",
		"texture": "res://assets/sprites/pilot_cabin/carpet.png",
		"pos": Vector2(188.8, 366), "solid": false, "z": -2},
	{"key": "rug_3", "name": "فرش",
		"texture": "res://assets/sprites/pilot_cabin/carpet.png",
		"pos": Vector2(176, 372.4), "solid": false, "z": -2},
	{"key": "rug_4", "name": "فرش",
		"texture": "res://assets/sprites/pilot_cabin/carpet.png",
		"pos": Vector2(182.4, 372.4), "solid": false, "z": -2},
	{"key": "rug_5", "name": "فرش",
		"texture": "res://assets/sprites/pilot_cabin/carpet.png",
		"pos": Vector2(188.8, 372.4), "solid": false, "z": -2},
	# --- Extra density: wider cockpit row, more storage/rest ---
	{"key": "console_west", "name": "کنسول کمکی",
		"texture": "res://assets/sprites/pilot_cabin/nav_console.png",
		"pos": Vector2(170, 282), "solid": true},
	{"key": "console_east", "name": "کنسول کمکی",
		"texture": "res://assets/sprites/pilot_cabin/command_console.png",
		"pos": Vector2(202, 282), "solid": true},
	{"key": "console_far_east", "name": "کنسول کمکی",
		"texture": "res://assets/sprites/pilot_cabin/flight_console.png",
		"pos": Vector2(210, 282), "solid": true},
	{"key": "chair_west", "name": "صندلی",
		"texture": "res://assets/sprites/pilot_cabin/pilot_chair.png",
		"pos": Vector2(178, 291), "solid": false},
	{"key": "chair_east", "name": "صندلی",
		"texture": "res://assets/sprites/pilot_cabin/desk_chair.png",
		"pos": Vector2(202, 291), "solid": false},
	{"key": "locker_2", "name": "کمد تجهیزات",
		"texture": "res://assets/sprites/pilot_cabin/locker.png",
		"pos": Vector2(128, 292), "solid": true},
	{"key": "locker_3", "name": "کمد تجهیزات",
		"texture": "res://assets/sprites/pilot_cabin/locker.png",
		"pos": Vector2(104, 311), "solid": true},
	{"key": "bed_3", "name": "تخت استراحت",
		"texture": "res://assets/sprites/pilot_cabin/bed.png",
		"pos": Vector2(114, 326), "solid": true},
	{"key": "bed_4", "name": "تخت استراحت",
		"texture": "res://assets/sprites/pilot_cabin/bed.png",
		"pos": Vector2(114, 334), "solid": true},
	{"key": "desk_west2", "name": "میز کار",
		"texture": "res://assets/sprites/pilot_cabin/desk.png",
		"pos": Vector2(157, 414), "solid": true},
	{"key": "desk_east2", "name": "میز کار",
		"texture": "res://assets/sprites/pilot_cabin/desk.png",
		"pos": Vector2(185, 414), "solid": true},
	{"key": "crate_4", "name": "جعبهٔ تجهیزات",
		"texture": "res://assets/sprites/pilot_cabin/crate.png",
		"pos": Vector2(244, 400), "solid": true},
	{"key": "crate_5", "name": "جعبهٔ تجهیزات",
		"texture": "res://assets/sprites/pilot_cabin/crate.png",
		"pos": Vector2(236, 408), "solid": true},
	{"key": "plant_west", "name": "گلدان",
		"texture": "res://assets/sprites/pilot_cabin/plant.png",
		"pos": Vector2(96, 368), "solid": true},
	{"key": "plant_east", "name": "گلدان",
		"texture": "res://assets/sprites/pilot_cabin/plant.png",
		"pos": Vector2(256, 368), "solid": true},
	{"key": "poster_2", "name": "پوستر",
		"texture": "res://assets/sprites/pilot_cabin/poster.png",
		"pos": Vector2(150, 282), "solid": false},
]
