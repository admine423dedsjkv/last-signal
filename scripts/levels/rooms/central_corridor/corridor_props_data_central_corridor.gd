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
##
## Upgrade 2027-01-01 (user feedback: no floor, too few props):
## adapted from the BoxStation primary central hallway crop
## (/area/station/hallway/primary/central, x95-130 y110-145 in
## BoxStation.dmm) — iron turf floor with a dark spine lane and
## trimline decals, wallmounts (APC, air/fire alarms, cameras,
## intercoms, newscasters, extinguisher cabinets, light tubes,
## vents) and denser wall-hugging furniture. Prop scale 0.6 -> 1.2.
## Extra sprite sources:
##   floor_iron/large/dark/plating  icons/turf/floors.dmi
##     'floor' / 'floor_large' / 'darkfull' / 'plating'
##   trimline.png     icons/turf/decals.dmi                 'trimline'
##   apc/air_alarm/fire_alarm/intercom/newscaster
##                    icons/obj/machines/wallmounts.dmi
##     'apc' / 'alarm0' / 'fire_0' / 'intercom' / 'newscaster_off'
##   camera.png       icons/obj/machines/camera.dmi         'camera'
##   extinguisher.png icons/obj/wallmounts.dmi              'extinguisher'
##   light_tube.png   icons/obj/lighting.dmi                'tube'
##   vent.png         icons/obj/machines/atmospherics/unary_devices.dmi
##     'vent_off'

const PROP_SCALE := 1.2

## Floor tiling (image px): one turf tile per FLOOR_CELL square,
## centres inside the floor polygon and outside the hole islands.
const FLOOR_CELL := 12.8
const FLOOR_TEXTURES := {
	"iron": "res://assets/sprites/central_corridor/floor_iron.png",
	"large": "res://assets/sprites/central_corridor/floor_large.png",
	"dark": "res://assets/sprites/central_corridor/floor_dark.png",
	"plating": "res://assets/sprites/central_corridor/floor_plating.png",
	"trimline": "res://assets/sprites/central_corridor/trimline.png",
}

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
	{"key": "camera_west", "name": "دوربین مداربسته", "texture": "res://assets/sprites/central_corridor/camera.png", "pos": Vector2(295, 258), "solid": false, "message": ""},
	{"key": "apc_west", "name": "واحد کنترل برق", "texture": "res://assets/sprites/central_corridor/apc.png", "pos": Vector2(368, 275), "solid": false, "message": ""},
	{"key": "extinguisher_west", "name": "کپسول آتش‌نشانی", "texture": "res://assets/sprites/central_corridor/extinguisher.png", "pos": Vector2(390, 305), "solid": false, "message": ""},
	{"key": "light_west", "name": "چراغ راهرو", "texture": "res://assets/sprites/central_corridor/light_tube.png", "pos": Vector2(340, 292), "solid": false, "message": ""},
	{"key": "vent_west", "name": "دریچهٔ تهویه", "texture": "res://assets/sprites/central_corridor/vent.png", "pos": Vector2(318, 362), "solid": false, "message": ""},
	{"key": "locker_west_b", "name": "کمد راهرو", "texture": "res://assets/sprites/central_corridor/locker.png", "pos": Vector2(300, 378), "solid": true, "message": ""},
	{"key": "plant_west_b", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_07.png", "pos": Vector2(375, 400), "solid": false, "message": ""},
	{"key": "bench_west_b", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(300, 438), "solid": true, "message": ""},
	{"key": "air_alarm_west", "name": "هشدار هوا", "texture": "res://assets/sprites/central_corridor/air_alarm.png", "pos": Vector2(392, 368), "solid": false, "message": ""},
	{"key": "bench_north", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(458, 312), "solid": true, "message": ""},
	{"key": "crate_north", "name": "جعبهٔ بار", "texture": "res://assets/sprites/central_corridor/crate.png", "pos": Vector2(602, 284), "solid": true, "message": ""},
	{"key": "poster_safety_north", "name": "پوستر ایمنی", "texture": "res://assets/sprites/central_corridor/poster_safety.png", "pos": Vector2(490, 305), "solid": false, "message": ""},
	{"key": "sign_evac_north", "name": "تابلوی تخلیه", "texture": "res://assets/sprites/central_corridor/sign_evac.png", "pos": Vector2(430, 305), "solid": false, "message": ""},
	{"key": "camera_north", "name": "دوربین مداربسته", "texture": "res://assets/sprites/central_corridor/camera.png", "pos": Vector2(630, 282), "solid": false, "message": ""},
	{"key": "extinguisher_north", "name": "کپسول آتش‌نشانی", "texture": "res://assets/sprites/central_corridor/extinguisher.png", "pos": Vector2(420, 284), "solid": false, "message": ""},
	{"key": "light_spine_a", "name": "چراغ راهرو", "texture": "res://assets/sprites/central_corridor/light_tube.png", "pos": Vector2(400, 352), "solid": false, "message": ""},
	{"key": "light_spine_b", "name": "چراغ راهرو", "texture": "res://assets/sprites/central_corridor/light_tube.png", "pos": Vector2(640, 352), "solid": false, "message": ""},
	{"key": "light_spine_c", "name": "چراغ راهرو", "texture": "res://assets/sprites/central_corridor/light_tube.png", "pos": Vector2(800, 368), "solid": false, "message": ""},
	{"key": "light_spine_d", "name": "چراغ راهرو", "texture": "res://assets/sprites/central_corridor/light_tube.png", "pos": Vector2(950, 368), "solid": false, "message": ""},
	{"key": "vent_center", "name": "دریچهٔ تهویه", "texture": "res://assets/sprites/central_corridor/vent.png", "pos": Vector2(700, 385), "solid": false, "message": ""},
	{"key": "intercom_center", "name": "اینترکام", "texture": "res://assets/sprites/central_corridor/intercom.png", "pos": Vector2(665, 330), "solid": false, "message": ""},
	{"key": "bench_southwall", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(505, 388), "solid": true, "message": ""},
	{"key": "crate_southwall", "name": "جعبهٔ بار", "texture": "res://assets/sprites/central_corridor/crate.png", "pos": Vector2(552, 390), "solid": true, "message": ""},
	{"key": "plant_southwall", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_07.png", "pos": Vector2(598, 392), "solid": false, "message": ""},
	{"key": "trash_southwall", "name": "سطل زباله", "texture": "res://assets/sprites/central_corridor/trash_bin.png", "pos": Vector2(462, 390), "solid": true, "message": ""},
	{"key": "bench_east_b", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(800, 416), "solid": true, "message": ""},
	{"key": "locker_east_b", "name": "کمد راهرو", "texture": "res://assets/sprites/central_corridor/locker.png", "pos": Vector2(985, 385), "solid": true, "message": ""},
	{"key": "crate_east_b", "name": "جعبهٔ بار", "texture": "res://assets/sprites/central_corridor/crate.png", "pos": Vector2(900, 382), "solid": true, "message": ""},
	{"key": "vending_east", "name": "دستگاه فروش خودکار", "texture": "res://assets/sprites/central_corridor/vending.png", "pos": Vector2(1014, 388), "solid": true, "message": ""},
	{"key": "apc_east", "name": "واحد کنترل برق", "texture": "res://assets/sprites/central_corridor/apc.png", "pos": Vector2(770, 338), "solid": false, "message": ""},
	{"key": "camera_east", "name": "دوربین مداربسته", "texture": "res://assets/sprites/central_corridor/camera.png", "pos": Vector2(1012, 300), "solid": false, "message": ""},
	{"key": "extinguisher_east", "name": "کپسول آتش‌نشانی", "texture": "res://assets/sprites/central_corridor/extinguisher.png", "pos": Vector2(905, 340), "solid": false, "message": ""},
	{"key": "newscaster_east", "name": "تابلو اخبار", "texture": "res://assets/sprites/central_corridor/newscaster.png", "pos": Vector2(845, 340), "solid": false, "message": ""},
	{"key": "air_alarm_east", "name": "هشدار هوا", "texture": "res://assets/sprites/central_corridor/air_alarm.png", "pos": Vector2(990, 338), "solid": false, "message": ""},
	{"key": "plant_east_b", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_07.png", "pos": Vector2(742, 420), "solid": false, "message": ""},
	{"key": "sign_doors_east", "name": "تابلوی درها", "texture": "res://assets/sprites/central_corridor/sign_doors.png", "pos": Vector2(720, 340), "solid": false, "message": ""},
	{"key": "bench_north_lobe", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(640, 238), "solid": true, "message": ""},
	{"key": "plant_north_lobe_b", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_14.png", "pos": Vector2(690, 215), "solid": false, "message": ""},
	{"key": "apc_north_lobe", "name": "واحد کنترل برق", "texture": "res://assets/sprites/central_corridor/apc.png", "pos": Vector2(632, 200), "solid": false, "message": ""},
	{"key": "camera_north_lobe", "name": "دوربین مداربسته", "texture": "res://assets/sprites/central_corridor/camera.png", "pos": Vector2(650, 175), "solid": false, "message": ""},
	{"key": "light_north_lobe", "name": "چراغ راهرو", "texture": "res://assets/sprites/central_corridor/light_tube.png", "pos": Vector2(660, 215), "solid": false, "message": ""},
	{"key": "extinguisher_north_lobe", "name": "کپسول آتش‌نشانی", "texture": "res://assets/sprites/central_corridor/extinguisher.png", "pos": Vector2(690, 252), "solid": false, "message": ""},
	{"key": "plant_south_lobe", "name": "گلدان راهرو", "texture": "res://assets/sprites/central_corridor/plant_07.png", "pos": Vector2(618, 502), "solid": false, "message": ""},
	{"key": "bench_south_lobe", "name": "نیمکت راهرو", "texture": "res://assets/sprites/central_corridor/bench.png", "pos": Vector2(665, 500), "solid": true, "message": ""},
	{"key": "trash_south_lobe", "name": "سطل زباله", "texture": "res://assets/sprites/central_corridor/trash_bin.png", "pos": Vector2(686, 526), "solid": true, "message": ""},
	{"key": "apc_south_lobe", "name": "واحد کنترل برق", "texture": "res://assets/sprites/central_corridor/apc.png", "pos": Vector2(686, 498), "solid": false, "message": ""},
	{"key": "light_south_lobe", "name": "چراغ راهرو", "texture": "res://assets/sprites/central_corridor/light_tube.png", "pos": Vector2(650, 520), "solid": false, "message": ""},
	{"key": "camera_south_lobe", "name": "دوربین مداربسته", "texture": "res://assets/sprites/central_corridor/camera.png", "pos": Vector2(680, 560), "solid": false, "message": ""},
	{"key": "intercom_south_lobe", "name": "اینترکام", "texture": "res://assets/sprites/central_corridor/intercom.png", "pos": Vector2(618, 522), "solid": false, "message": ""},
	{"key": "fire_alarm_center", "name": "هشدار آتش", "texture": "res://assets/sprites/central_corridor/fire_alarm.png", "pos": Vector2(585, 330), "solid": false, "message": ""},
	{"key": "intercom_east", "name": "اینترکام", "texture": "res://assets/sprites/central_corridor/intercom.png", "pos": Vector2(1016, 420), "solid": false, "message": ""},
	{"key": "newscaster_west", "name": "تابلو اخبار", "texture": "res://assets/sprites/central_corridor/newscaster.png", "pos": Vector2(330, 430), "solid": false, "message": ""},
	{"key": "vent_east", "name": "دریچهٔ تهویه", "texture": "res://assets/sprites/central_corridor/vent.png", "pos": Vector2(960, 385), "solid": false, "message": ""},
	{"key": "vent_north", "name": "دریچهٔ تهویه", "texture": "res://assets/sprites/central_corridor/vent.png", "pos": Vector2(520, 315), "solid": false, "message": ""},
]
