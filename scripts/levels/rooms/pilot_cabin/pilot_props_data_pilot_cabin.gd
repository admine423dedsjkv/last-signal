extends RefCounted
## Last Signal — pilot_cabin (کابین خلبان) furniture + floor data (2027-01-01).
##
## Absolute separation: this file belongs to pilot_cabin only. Layout
## adapted from the SPLURT BoxStation map crop
## /area/station/command/heads_quarters/captain (x117-127, y119-132)
## + dorms: wood/carpet living floor, dark-iron cockpit strip, fancy
## tables, comfy chairs, beds, lockers, plants, posters, cables.
## Sprites extracted from assets/splurt/ (AGPL-3.0) with
## tools/extract_dmi.py into assets/sprites/pilot_cabin/:
##   floor_wood / floor_wood_parquet: turf/floors.dmi 'wood'/'wood_parquet'
##   floor_dark_iron / floor_dark: turf/floors.dmi 'dark_large'/'dark'
##   floor_carpet_black: turf/floors/carpet_black.dmi 'carpet_black-15'
##   consoles: obj/machines/modular_console.dmi base+screen overlays
##   chairs/stool/comfy/wooden: obj/chairs.dmi; minimap: obj/machines/minimap_table.dmi
##   locker: obj/storage/closet.dmi 'generic'; crate: obj/storage/crates.dmi
##   bed/bedsheet: obj/bed.dmi, obj/bedsheets.dmi; desk: smooth_structures/fancy_table.dmi
##   plant*: obj/fluff/flora/plants.dmi; poster*: obj/poster.dmi
##   lamp/wall_light: obj/lighting.dmi 'floor'/'ltube'; book/ebook: obj/storage/book.dmi
##   mug: obj/drinks/coffee.dmi 'coffee_cup'; cable: obj/pipes_n_cables/layer_cable.dmi
##   sign_*: obj/signs.dmi; spacesuit/helmet/extinguisher as before.
## Positions are IMAGE px; room script multiplies by MAP_SCALE (3.0).
## Prop scale 1.2 (one 32px tile = 38.4 world px = 12.8 image px),
## matching the floor grid. Spawn (176, 353), east doorway (279, 345)
## and the path between them stay clear of solids.

const PROP_SCALE := 1.2
const CELL := 32
## Floor grid cell in image px (38.4 world px at scale 1.2).
const FLOOR_CELL := 12.8
const FLOOR_TEXTURES := {
	"cockpit": "res://assets/sprites/pilot_cabin/floor_dark_iron.png",
	"cockpit_alt": "res://assets/sprites/pilot_cabin/floor_dark.png",
	"rest": "res://assets/sprites/pilot_cabin/floor_carpet_black.png",
	"wood": "res://assets/sprites/pilot_cabin/floor_wood.png",
}

## Floor zone for a tile centre (image px), adapted from the
## BoxStation captain-quarters turf census: dark iron in the
## cockpit strip, black carpet in the rest corner, executive
## carpet at the desk row, wood/parquet checker elsewhere.
static func floor_zone(pos: Vector2, col: int, row: int) -> String:
	if pos.y < 308.0:
		return "cockpit" if (col + row) % 2 == 0 else "cockpit_alt"
	if pos.x < 145.0:
		return "rest"
	return "wood"

## key, Persian name, texture, position (image px), solid, and for
## interactables: label + message shown by the wiring on interact.
const PROPS := [
	{"key": "console_0", "name": "کنسول کاکپیت", "texture": "res://assets/sprites/pilot_cabin/command_console.png", "pos": Vector2(143, 284), "solid": true},
	{"key": "console_1", "name": "کنسول کاکپیت", "texture": "res://assets/sprites/pilot_cabin/nav_console.png", "pos": Vector2(156, 284), "solid": true},
	{"key": "console_2", "name": "کنسول کاکپیت", "texture": "res://assets/sprites/pilot_cabin/command_console.png", "pos": Vector2(169, 284), "solid": true},
	{"key": "console_3", "name": "کنسول پرواز", "texture": "res://assets/sprites/pilot_cabin/flight_console.png", "pos": Vector2(182, 284), "solid": true, "label": "بررسی کنسول پرواز", "message": "کنسول پرواز خاموش است. مسیر آخرین پرواز هنوز روی صفحه مانده: نزدیک‌شدن ORION به ناهنجاری، بدون مقصد برگشت."},
	{"key": "console_4", "name": "کنسول کاکپیت", "texture": "res://assets/sprites/pilot_cabin/nav_console.png", "pos": Vector2(195, 284), "solid": true},
	{"key": "console_5", "name": "کنسول کاکپیت", "texture": "res://assets/sprites/pilot_cabin/command_console.png", "pos": Vector2(208, 284), "solid": true},
	{"key": "console_6", "name": "کنسول کاکپیت", "texture": "res://assets/sprites/pilot_cabin/nav_console.png", "pos": Vector2(221, 284), "solid": true},
	{"key": "cockpit_chair_0", "name": "صندلی کاکپیت", "texture": "res://assets/sprites/pilot_cabin/pilot_chair.png", "pos": Vector2(156, 297), "solid": false},
	{"key": "cockpit_chair_1", "name": "صندلی کاکپیت", "texture": "res://assets/sprites/pilot_cabin/desk_chair.png", "pos": Vector2(169, 297), "solid": false},
	{"key": "cockpit_chair_2", "name": "صندلی خلبان", "texture": "res://assets/sprites/pilot_cabin/pilot_chair.png", "pos": Vector2(182, 297), "solid": false},
	{"key": "cockpit_chair_3", "name": "صندلی کاکپیت", "texture": "res://assets/sprites/pilot_cabin/desk_chair.png", "pos": Vector2(195, 297), "solid": false},
	{"key": "cockpit_chair_4", "name": "صندلی کاکپیت", "texture": "res://assets/sprites/pilot_cabin/pilot_chair.png", "pos": Vector2(208, 297), "solid": false},
	{"key": "cable_cockpit_0", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(143, 290.5), "solid": false, "z": -1},
	{"key": "cable_cockpit_1", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(156, 290.5), "solid": false, "z": -1},
	{"key": "cable_cockpit_2", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(169, 290.5), "solid": false, "z": -1},
	{"key": "cable_cockpit_3", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(182, 290.5), "solid": false, "z": -1},
	{"key": "cable_cockpit_4", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(195, 290.5), "solid": false, "z": -1},
	{"key": "cable_cockpit_5", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(208, 290.5), "solid": false, "z": -1},
	{"key": "cable_cockpit_6", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(221, 290.5), "solid": false, "z": -1},
	{"key": "minimap_table", "name": "میز نقشهٔ ایستگاه", "texture": "res://assets/sprites/pilot_cabin/minimap_table.png", "pos": Vector2(242, 284), "solid": true},
	{"key": "plant_north", "name": "گلدان", "texture": "res://assets/sprites/pilot_cabin/plant.png", "pos": Vector2(262, 284), "solid": true},
	{"key": "poster_west", "name": "پوستر", "texture": "res://assets/sprites/pilot_cabin/poster.png", "pos": Vector2(132, 290), "solid": false},
	{"key": "poster_east", "name": "پوستر", "texture": "res://assets/sprites/pilot_cabin/poster2.png", "pos": Vector2(262, 300), "solid": false},
	{"key": "extinguisher", "name": "کپسول آتش‌نشانی", "texture": "res://assets/sprites/pilot_cabin/extinguisher.png", "pos": Vector2(264, 316), "solid": false},
	{"key": "stool_cockpit", "name": "چهارپایه", "texture": "res://assets/sprites/pilot_cabin/stool.png", "pos": Vector2(234, 297), "solid": false},
	{"key": "sign_space", "name": "تابلوی فضا", "texture": "res://assets/sprites/pilot_cabin/sign_space.png", "pos": Vector2(128, 296), "solid": false},
	{"key": "locker_personal", "name": "کمد شخصی خلبان", "texture": "res://assets/sprites/pilot_cabin/locker.png", "pos": Vector2(98, 322), "solid": true, "label": "باز کردن کمد شخصی", "message": "کمد شخصی خلبان: لباس پرواز، دفترچه و عکسی از زمین. همه‌چیز مرتب است؛ انگار صاحبش همین حالا برمی‌گردد. ولی خدمه ناپدید شده‌اند."},
	{"key": "locker_west2", "name": "کمد تجهیزات", "texture": "res://assets/sprites/pilot_cabin/locker.png", "pos": Vector2(98, 337), "solid": true},
	{"key": "locker_west3", "name": "کمد تجهیزات", "texture": "res://assets/sprites/pilot_cabin/locker.png", "pos": Vector2(98, 352), "solid": true},
	{"key": "spacesuit", "name": "لباس فضایی", "texture": "res://assets/sprites/pilot_cabin/spacesuit.png", "pos": Vector2(112, 322), "solid": true},
	{"key": "helmet", "name": "کلاه پرواز", "texture": "res://assets/sprites/pilot_cabin/helmet.png", "pos": Vector2(112, 337), "solid": false},
	{"key": "locker_east", "name": "کمد تجهیزات", "texture": "res://assets/sprites/pilot_cabin/locker.png", "pos": Vector2(126, 322), "solid": true},
	{"key": "plant_west", "name": "گلدان", "texture": "res://assets/sprites/pilot_cabin/plant2.png", "pos": Vector2(126, 337), "solid": true},
	{"key": "bed_0", "name": "تخت استراحت", "texture": "res://assets/sprites/pilot_cabin/bed.png", "pos": Vector2(104, 378), "solid": true},
	{"key": "bedsheet_0", "name": "ملحفهٔ تخت", "texture": "res://assets/sprites/pilot_cabin/bedsheet_blue.png", "pos": Vector2(104, 378), "solid": false, "z": 2},
	{"key": "bed_1", "name": "تخت استراحت", "texture": "res://assets/sprites/pilot_cabin/bed.png", "pos": Vector2(120, 378), "solid": true},
	{"key": "bedsheet_1", "name": "ملحفهٔ تخت", "texture": "res://assets/sprites/pilot_cabin/bedsheet_white.png", "pos": Vector2(120, 378), "solid": false, "z": 2},
	{"key": "bed_2", "name": "تخت استراحت", "texture": "res://assets/sprites/pilot_cabin/bed.png", "pos": Vector2(104, 392), "solid": true},
	{"key": "bedsheet_2", "name": "ملحفهٔ تخت", "texture": "res://assets/sprites/pilot_cabin/bedsheet_blue.png", "pos": Vector2(104, 392), "solid": false, "z": 2},
	{"key": "bed_3", "name": "تخت استراحت", "texture": "res://assets/sprites/pilot_cabin/bed.png", "pos": Vector2(120, 392), "solid": true},
	{"key": "bedsheet_3", "name": "ملحفهٔ تخت", "texture": "res://assets/sprites/pilot_cabin/bedsheet_white.png", "pos": Vector2(120, 392), "solid": false, "z": 2},
	{"key": "plant_southwest", "name": "گلدان", "texture": "res://assets/sprites/pilot_cabin/plant3.png", "pos": Vector2(98, 404), "solid": true},
	{"key": "lamp_west", "name": "چراغ ایستاده", "texture": "res://assets/sprites/pilot_cabin/floor_lamp.png", "pos": Vector2(136, 392), "solid": false},
	{"key": "comfy_west1", "name": "مبل راحتی", "texture": "res://assets/sprites/pilot_cabin/comfy_chair.png", "pos": Vector2(136, 364), "solid": false},
	{"key": "comfy_west2", "name": "مبل راحتی", "texture": "res://assets/sprites/pilot_cabin/comfy_chair.png", "pos": Vector2(136, 378), "solid": false},
	{"key": "rug_0_0", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(156, 366), "solid": false, "z": -2},
	{"key": "rug_0_1", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(169, 366), "solid": false, "z": -2},
	{"key": "rug_0_2", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(182, 366), "solid": false, "z": -2},
	{"key": "rug_0_3", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(195, 366), "solid": false, "z": -2},
	{"key": "rug_1_0", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(156, 379), "solid": false, "z": -2},
	{"key": "rug_1_1", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(169, 379), "solid": false, "z": -2},
	{"key": "rug_1_2", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(182, 379), "solid": false, "z": -2},
	{"key": "rug_1_3", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(195, 379), "solid": false, "z": -2},
	{"key": "rug_2_0", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(156, 392), "solid": false, "z": -2},
	{"key": "rug_2_1", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(169, 392), "solid": false, "z": -2},
	{"key": "rug_2_2", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(182, 392), "solid": false, "z": -2},
	{"key": "rug_2_3", "name": "فرش", "texture": "res://assets/sprites/pilot_cabin/floor_carpet_black.png", "pos": Vector2(195, 392), "solid": false, "z": -2},
	{"key": "comfy_centre_w", "name": "مبل راحتی", "texture": "res://assets/sprites/pilot_cabin/comfy_chair.png", "pos": Vector2(146, 379), "solid": false},
	{"key": "comfy_centre_e", "name": "مبل راحتی", "texture": "res://assets/sprites/pilot_cabin/comfy_chair.png", "pos": Vector2(208, 379), "solid": false},
	{"key": "side_table", "name": "میز کنار مبل", "texture": "res://assets/sprites/pilot_cabin/desk.png", "pos": Vector2(146, 366), "solid": true},
	{"key": "book_side", "name": "کتاب", "texture": "res://assets/sprites/pilot_cabin/book.png", "pos": Vector2(146, 366), "solid": false, "z": 2},
	{"key": "mug_side", "name": "لیوان قهوه", "texture": "res://assets/sprites/pilot_cabin/mug.png", "pos": Vector2(150, 370), "solid": false, "z": 2},
	{"key": "plant_centre_w", "name": "گلدان", "texture": "res://assets/sprites/pilot_cabin/plant.png", "pos": Vector2(140, 340), "solid": true},
	{"key": "plant_centre_e", "name": "گلدان", "texture": "res://assets/sprites/pilot_cabin/plant2.png", "pos": Vector2(222, 326), "solid": true},
	{"key": "stool_centre", "name": "چهارپایه", "texture": "res://assets/sprites/pilot_cabin/stool.png", "pos": Vector2(208, 366), "solid": false},
	{"key": "wooden_chair_centre", "name": "صندلی چوبی", "texture": "res://assets/sprites/pilot_cabin/wooden_chair.png", "pos": Vector2(182, 404), "solid": false},
	{"key": "desk_0", "name": "میز کار", "texture": "res://assets/sprites/pilot_cabin/desk.png", "pos": Vector2(150, 424), "solid": true},
	{"key": "desk_1", "name": "میز کار", "texture": "res://assets/sprites/pilot_cabin/desk.png", "pos": Vector2(163, 424), "solid": true},
	{"key": "desk_2", "name": "میز کار", "texture": "res://assets/sprites/pilot_cabin/desk.png", "pos": Vector2(176, 424), "solid": true},
	{"key": "desk_3", "name": "میز کار", "texture": "res://assets/sprites/pilot_cabin/desk.png", "pos": Vector2(189, 424), "solid": true},
	{"key": "desk_4", "name": "میز کار", "texture": "res://assets/sprites/pilot_cabin/desk.png", "pos": Vector2(202, 424), "solid": true},
	{"key": "desk_5", "name": "میز کار", "texture": "res://assets/sprites/pilot_cabin/desk.png", "pos": Vector2(215, 424), "solid": true},
	{"key": "desk_chair_0", "name": "صندلی میز کار", "texture": "res://assets/sprites/pilot_cabin/desk_chair.png", "pos": Vector2(163, 411), "solid": false},
	{"key": "desk_chair_1", "name": "صندلی میز کار", "texture": "res://assets/sprites/pilot_cabin/desk_chair.png", "pos": Vector2(189, 411), "solid": false},
	{"key": "desk_chair_2", "name": "صندلی میز کار", "texture": "res://assets/sprites/pilot_cabin/desk_chair.png", "pos": Vector2(215, 411), "solid": false},
	{"key": "desk_clutter_0", "name": "وسایل روی میز", "texture": "res://assets/sprites/pilot_cabin/book.png", "pos": Vector2(150, 424), "solid": false, "z": 2},
	{"key": "desk_clutter_1", "name": "وسایل روی میز", "texture": "res://assets/sprites/pilot_cabin/ebook.png", "pos": Vector2(163, 424), "solid": false, "z": 2},
	{"key": "desk_clutter_2", "name": "وسایل روی میز", "texture": "res://assets/sprites/pilot_cabin/mug.png", "pos": Vector2(176, 424), "solid": false, "z": 2},
	{"key": "desk_clutter_3", "name": "وسایل روی میز", "texture": "res://assets/sprites/pilot_cabin/book.png", "pos": Vector2(189, 424), "solid": false, "z": 2},
	{"key": "desk_clutter_4", "name": "وسایل روی میز", "texture": "res://assets/sprites/pilot_cabin/floor_lamp.png", "pos": Vector2(202, 424), "solid": false, "z": 2},
	{"key": "desk_clutter_5", "name": "وسایل روی میز", "texture": "res://assets/sprites/pilot_cabin/ebook.png", "pos": Vector2(215, 424), "solid": false, "z": 2},
	{"key": "plant_south", "name": "گلدان", "texture": "res://assets/sprites/pilot_cabin/plant.png", "pos": Vector2(137, 424), "solid": true},
	{"key": "crate_south", "name": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/pilot_cabin/crate.png", "pos": Vector2(232, 424), "solid": true},
	{"key": "crate_east_0", "name": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/pilot_cabin/crate.png", "pos": Vector2(238, 380), "solid": true},
	{"key": "crate_east_1", "name": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/pilot_cabin/crate.png", "pos": Vector2(252, 380), "solid": true},
	{"key": "crate_east_2", "name": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/pilot_cabin/crate.png", "pos": Vector2(238, 394), "solid": true},
	{"key": "crate_east_3", "name": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/pilot_cabin/crate.png", "pos": Vector2(252, 394), "solid": true},
	{"key": "crate_east_4", "name": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/pilot_cabin/crate.png", "pos": Vector2(245, 408), "solid": true},
	{"key": "locker_east_wall", "name": "کمد تجهیزات", "texture": "res://assets/sprites/pilot_cabin/locker.png", "pos": Vector2(264, 380), "solid": true},
	{"key": "plant_east", "name": "گلدان", "texture": "res://assets/sprites/pilot_cabin/plant3.png", "pos": Vector2(264, 408), "solid": true},
	{"key": "sign_evac", "name": "تابلوی خروج اضطراری", "texture": "res://assets/sprites/pilot_cabin/sign_evac.png", "pos": Vector2(264, 330), "solid": false},
	{"key": "cable_east", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_v.png", "pos": Vector2(232, 394), "solid": false, "z": -1},
	{"key": "wall_light_0", "name": "چراغ ایستاده", "texture": "res://assets/sprites/pilot_cabin/floor_lamp.png", "pos": Vector2(136, 288), "solid": false},
	{"key": "wall_light_1", "name": "چراغ ایستاده", "texture": "res://assets/sprites/pilot_cabin/floor_lamp.png", "pos": Vector2(230, 276), "solid": false},
	{"key": "wall_light_2", "name": "چراغ ایستاده", "texture": "res://assets/sprites/pilot_cabin/floor_lamp.png", "pos": Vector2(92, 340), "solid": false},
	{"key": "wall_light_3", "name": "چراغ ایستاده", "texture": "res://assets/sprites/pilot_cabin/floor_lamp.png", "pos": Vector2(180, 438), "solid": false},
	{"key": "wall_light_4", "name": "چراغ ایستاده", "texture": "res://assets/sprites/pilot_cabin/floor_lamp.png", "pos": Vector2(264, 366), "solid": false},
	{"key": "crate_northeast_0", "name": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/pilot_cabin/crate.png", "pos": Vector2(230, 318), "solid": true},
	{"key": "crate_northeast_1", "name": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/pilot_cabin/crate.png", "pos": Vector2(246, 318), "solid": false},
	{"key": "plant_northeast", "name": "گلدان", "texture": "res://assets/sprites/pilot_cabin/plant.png", "pos": Vector2(214, 318), "solid": true},
	{"key": "comfy_east", "name": "مبل راحتی", "texture": "res://assets/sprites/pilot_cabin/comfy_chair.png", "pos": Vector2(222, 379), "solid": false},
	{"key": "stool_east", "name": "چهارپایه", "texture": "res://assets/sprites/pilot_cabin/stool.png", "pos": Vector2(222, 392), "solid": false},
	{"key": "cable_centre_0", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(208, 330), "solid": false, "z": -1},
	{"key": "cable_centre_1", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(221, 330), "solid": false, "z": -1},
	{"key": "cable_centre_2", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(234, 330), "solid": false, "z": -1},
	{"key": "cable_centre_3", "name": "کابل کف", "texture": "res://assets/sprites/pilot_cabin/cable_h.png", "pos": Vector2(247, 330), "solid": false, "z": -1},
	{"key": "lamp_centre_east", "name": "چراغ ایستاده", "texture": "res://assets/sprites/pilot_cabin/floor_lamp.png", "pos": Vector2(208, 318), "solid": false},
	{"key": "book_centre", "name": "کتاب", "texture": "res://assets/sprites/pilot_cabin/ebook.png", "pos": Vector2(182, 379), "solid": false, "z": 2},
	{"key": "mug_centre", "name": "لیوان قهوه", "texture": "res://assets/sprites/pilot_cabin/mug.png", "pos": Vector2(195, 392), "solid": false, "z": 2},
]
