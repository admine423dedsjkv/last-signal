extends RefCounted
## Last Signal — central_corridor (راهروی مرکزی) props, furnished 2027-01-01.
##
## Absolute separation: this data belongs to central_corridor only.
## Positions are IMAGE px (1280x720 ship map); the room script applies
## MAP_SCALE (3.0) at build, like ship_map_data_central_corridor.gd.
## Every placement was checked inside the floor polygon, outside the
## hole islands, >= 23 image px from every door walk-through segment
## (test_orion_rooms DOORS + comms walk) and clear of the canonical
## spawn (520, 350): this corridor is the hub, so props hug walls and
## corners and the walk lanes stay open.
##
## Sprites extracted from the SPLURT library (assets/splurt/, AGPL-3.0)
## with tools/extract_dmi.py; source .dmi + icon_state per texture:
##   locker.png       icons/obj/storage/closet.dmi          'generic'
##   plant_01/07/14   icons/obj/fluff/flora/plants.dmi      'plant-01/07/14'
##   poster_safety    icons/obj/poster.dmi                  'here_for_your_safety'
##   poster_drink     icons/obj/poster.dmi                  'robust_softdrinks'
##   bench.png        icons/obj/chairs_wide.dmi             'sofamiddle'
##   crate.png        icons/obj/storage/crates.dmi          'crate'
##   trash_bin.png    icons/obj/storage/crates.dmi          'largebing'
##   info_console.png icons/obj/machines/modular_console.dmi 'console'
##   vending.png      icons/obj/machines/vending.dmi        'snack'
##   sign_evac.png    icons/obj/signs.dmi                   'evac'
##   sign_doors.png   icons/obj/signs.dmi                   'doors'
## Extracted PNGs live in assets/sprites/central_corridor/ (shared art).

const PROP_SCALE := 0.6

## key, Persian name, texture, position (image px), solid, message.
## A non-empty message makes the prop an interactable (the room's own
## corridor_console_central_corridor.gd copy); "" = plain prop/decor.
const PROPS := [
	{"key": "locker_west", "name": "کمد راهرو", "texture": "res://assets/sprites/central_corridor/locker.png", "pos": Vector2(300, 272), "solid": true, "message": ""},
	{"key": "plant_northwest", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_01.png", "pos": Vector2(332, 258), "solid": false, "message": ""},
	{"key": "poster_safety_west", "name": "پوستر ایمنی", "texture": "res://assets/sprites/central_corridor/poster_safety.png", "pos": Vector2(365, 278), "solid": false, "message": ""},
	{"key": "sign_doors_west", "name": "تابلوی درها", "texture": "res://assets/sprites/central_corridor/sign_doors.png", "pos": Vector2(288, 300), "solid": false, "message": ""},
	{"key": "plant_west", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_07.png", "pos": Vector2(300, 318), "solid": false, "message": ""},
	{"key": "bench_west", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(305, 405), "solid": true, "message": ""},
	{"key": "crate_southwest", "name": "جعبهٔ بار", "texture": "res://assets/sprites/central_corridor/crate.png", "pos": Vector2(275, 428), "solid": true, "message": ""},
	{"key": "trash_west", "name": "سطل زباله", "texture": "res://assets/sprites/central_corridor/trash_bin.png", "pos": Vector2(345, 415), "solid": true, "message": ""},
	{"key": "info_console", "name": "کنسول راهنمای ایستگاه", "texture": "res://assets/sprites/central_corridor/info_console.png", "pos": Vector2(565, 310), "solid": true, "message": "کنسول راهنما: بخش پزشکی جنوب‌غربی، آزمایشگاه شمال‌غربی، کنترل مرکزی شمال‌شرقی، نیروگاه جنوب‌شرقی، کابین خلبان غرب و مخابرات شرق راهروست."},
	{"key": "vending_machine", "name": "دستگاه فروش خودکار", "texture": "res://assets/sprites/central_corridor/vending.png", "pos": Vector2(600, 312), "solid": true, "message": "دستگاه فروش خودکار خاموش است؛ برق ORION قطع شده و چیزی تحویل نمی‌دهد."},
	{"key": "bench_center", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(470, 382), "solid": true, "message": ""},
	{"key": "plant_north_center", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_14.png", "pos": Vector2(655, 300), "solid": false, "message": ""},
	{"key": "sign_evac_east", "name": "تابلوی تخلیه", "texture": "res://assets/sprites/central_corridor/sign_evac.png", "pos": Vector2(780, 345), "solid": false, "message": ""},
	{"key": "trash_center", "name": "سطل زباله", "texture": "res://assets/sprites/central_corridor/trash_bin.png", "pos": Vector2(720, 420), "solid": true, "message": ""},
	{"key": "plant_center", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_01.png", "pos": Vector2(760, 415), "solid": false, "message": ""},
	{"key": "bench_east", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(860, 408), "solid": true, "message": ""},
	{"key": "poster_drink_east", "name": "پوستر نوشابه", "texture": "res://assets/sprites/central_corridor/poster_drink.png", "pos": Vector2(895, 402), "solid": false, "message": ""},
	{"key": "crate_east", "name": "جعبهٔ بار", "texture": "res://assets/sprites/central_corridor/crate.png", "pos": Vector2(975, 415), "solid": true, "message": ""},
	{"key": "plant_east", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_07.png", "pos": Vector2(1008, 418), "solid": false, "message": ""},
	{"key": "locker_east", "name": "کمد راهرو", "texture": "res://assets/sprites/central_corridor/locker.png", "pos": Vector2(985, 310), "solid": true, "message": ""},
	{"key": "plant_north_lobe", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_14.png", "pos": Vector2(645, 185), "solid": false, "message": ""},
	{"key": "sign_doors_north", "name": "تابلوی درها", "texture": "res://assets/sprites/central_corridor/sign_doors.png", "pos": Vector2(638, 215), "solid": false, "message": ""},
	{"key": "locker_north", "name": "کمد راهرو", "texture": "res://assets/sprites/central_corridor/locker.png", "pos": Vector2(680, 225), "solid": true, "message": ""},
	{"key": "crate_south", "name": "جعبهٔ بار", "texture": "res://assets/sprites/central_corridor/crate.png", "pos": Vector2(660, 520), "solid": true, "message": ""},
	{"key": "bench_south", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(630, 525), "solid": true, "message": ""},
	{"key": "locker_south", "name": "کمد راهرو", "texture": "res://assets/sprites/central_corridor/locker.png", "pos": Vector2(675, 548), "solid": true, "message": ""},
]
