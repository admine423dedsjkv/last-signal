extends RefCounted
## Last Signal — engine_room (نیروگاه) prop + floor layout (2027-01-01,
## upgraded after user feedback: real floor, denser furnishing).
##
## Absolute separation: this data belongs to engine_room alone.
## Positions are IMAGE px (1280x720 ship map); the room script
## multiplies by MAP_SCALE (3.0) to get world px, exactly like
## ship_map_data_engine_room.gd. Prop scale 1.2 for 32px SS13 sprites
## (one prop = one 12.8 image-px floor cell, SS13 tile parity).
##
## Layout adapted from the SPLURT BoxStation map crop
## /area/station/engineering/main (x96-131, y64-87) + supermatter
## room: plating/engine turf, supermatter chamber NE with tesla
## coils + grounding rods, turbine/locker west wall, canister bank
## south, machine rows, cables everywhere.
##
## Art: extracted from the SPLURT library in assets/splurt/
## (AGPL-3.0, see assets/splurt/README.md) with tools/extract_dmi.py.
## Source .dmi + icon_state per texture:
##   floor_engine.png     icons/turf/floors.dmi                     'engine'
##   floor_plating.png    icons/turf/floors.dmi                     'plating'
##   floor_large.png      icons/turf/floors.dmi                     'floor_large'
##   floor_dark.png       icons/turf/floors.dmi                     'darkfull'
##   floor_hazard.png     icons/turf/floors.dmi                     'titanium_yellow'
##   turbine.png          icons/obj/machines/engine/turbine.dmi     'outlet_off' dir 0
##   turbine_rotor.png    icons/obj/machines/engine/turbine.dmi     'core_rotor'
##   apc.png              modular_skyrat/modules/aesthetics/apc/icons/apc.dmi 'apco3-0'
##   toolbox.png          icons/obj/storage/toolbox.dmi             'yellow'
##   supermatter.png      icons/obj/machines/engine/supermatter.dmi 'sm'
##   tesla_coil.png       icons/obj/machines/engine/tesla_coil.dmi  'coil1'
##   grounding_rod.png    icons/obj/machines/engine/tesla_coil.dmi  'grounding_rod1'
##   gravity_gen.png      icons/obj/machines/gravity_generator.dmi  'on_5'
##   console_power.png    icons/obj/machines/computer.dmi           'power'
##   console_turbine.png  icons/obj/machines/computer.dmi           'turbinecomp'
##   console_atmos.png    icons/obj/machines/computer.dmi           'area_atmos'
##   console_alert.png    icons/obj/machines/computer.dmi           'alert:1'
##   cell_charger.png     icons/obj/machines/cell_charger.dmi       'ccharger'
##   canister_plasma.png  icons/obj/canisters.dmi                   'plasma'
##   canister_oxygen.png  icons/obj/canisters.dmi                   'oxygen'
##   canister_emergency.png icons/obj/canisters.dmi                 'emergency_engi'
##   locker_tool.png      icons/obj/storage/closet.dmi              'emergency'
##   locker_atmos.png     icons/obj/storage/closet.dmi              'atmos'
##   crate_engi.png       icons/obj/storage/crates.dmi              'engi_crate'
##   sign_engine.png      icons/obj/signs.dmi                       'engine'
##   sign_radiation.png   icons/obj/signs.dmi                       'radiation'
##   teg.png              icons/obj/machines/thermoelectric.dmi     'teg-op3'
##   status_display.png   icons/obj/machines/status_display.dmi     'greenalert'
##   alarm.png            icons/obj/machines/wallmounts.dmi         'alarm_b1'
##   light_tube.png       icons/obj/lighting.dmi                    'tube'
##   extinguisher.png     icons/obj/wallmounts.dmi                  'extinguisher'
##   chair.png            icons/obj/chairs.dmi                      'officechair_dark'
##   vent.png             icons/obj/machines/atmospherics/unary_devices.dmi 'vent_map_on-2'
##   cable_h.png          icons/obj/pipes_n_cables/layer_cable.dmi  'l1-4-8'
##   cable_v.png          icons/obj/pipes_n_cables/layer_cable.dmi  'l1-1-2'

const PROP_SCALE := 1.2
const CELL := 32
## Floor grid: one SS13 tile = 12.8 image px = 38.4 world px, so a
## 32px turf sprite at scale 1.2 exactly covers one cell.
const FLOOR_CELL_IMAGE := 12.8
const FLOOR_TEXTURES := {
	"engine": "res://assets/sprites/engine_room/floor_engine.png",
	"plating": "res://assets/sprites/engine_room/floor_plating.png",
	"large": "res://assets/sprites/engine_room/floor_large.png",
	"dark": "res://assets/sprites/engine_room/floor_dark.png",
	"hazard": "res://assets/sprites/engine_room/floor_hazard.png",
}
## Supermatter chamber centre (image px) for the hazard-trim ring.
const SUPERMATTER_POS := Vector2(912, 435)

## Each prop: key, Persian name, texture, image-px position, solid,
## and an optional Persian interact message ("" = not interactable).
const PROPS := [

	{"key": "supermatter", "name_fa": "بلور سوپرمتر", "texture": "res://assets/sprites/engine_room/supermatter.png", "pos": Vector2(912, 435), "solid": true, "message": ""},
	{"key": "tesla_coil", "name_fa": "سیم‌پیچ تسلا", "texture": "res://assets/sprites/engine_room/tesla_coil.png", "pos": Vector2(938, 452), "solid": true, "message": ""},
	{"key": "tesla_coil_b", "name_fa": "سیم‌پیچ تسلا", "texture": "res://assets/sprites/engine_room/tesla_coil.png", "pos": Vector2(938, 482), "solid": true, "message": ""},
	{"key": "grounding_rod", "name_fa": "میلهٔ اتصال زمین", "texture": "res://assets/sprites/engine_room/grounding_rod.png", "pos": Vector2(888, 455), "solid": true, "message": ""},
	{"key": "grounding_rod_b", "name_fa": "میلهٔ اتصال زمین", "texture": "res://assets/sprites/engine_room/grounding_rod.png", "pos": Vector2(932, 425), "solid": true, "message": ""},
	{"key": "grounding_rod_c", "name_fa": "میلهٔ اتصال زمین", "texture": "res://assets/sprites/engine_room/grounding_rod.png", "pos": Vector2(888, 432), "solid": true, "message": ""},
	{"key": "sign_radiation", "name_fa": "تابلوی خطر تشعشع", "texture": "res://assets/sprites/engine_room/sign_radiation.png", "pos": Vector2(908, 414), "solid": false, "message": ""},
	{"key": "sign_radiation_b", "name_fa": "تابلوی خطر تشعشع", "texture": "res://assets/sprites/engine_room/sign_radiation.png", "pos": Vector2(880, 445), "solid": false, "message": ""},
	{"key": "status_sm", "name_fa": "نمایشگر وضعیت سوپرمتر", "texture": "res://assets/sprites/engine_room/status_display.png", "pos": Vector2(912, 410), "solid": false, "message": ""},
	{"key": "alarm_sm", "name_fa": "آژیر خطر", "texture": "res://assets/sprites/engine_room/alarm.png", "pos": Vector2(940, 415), "solid": false, "message": ""},
	{"key": "vent_sm", "name_fa": "دریچهٔ تهویه", "texture": "res://assets/sprites/engine_room/vent.png", "pos": Vector2(895, 478), "solid": false, "message": ""},
	{"key": "light_sm", "name_fa": "چراغ نیروگاه", "texture": "res://assets/sprites/engine_room/light_tube.png", "pos": Vector2(912, 452), "solid": false, "message": ""},
	{"key": "extinguisher_sm", "name_fa": "کپسول آتش‌نشانی", "texture": "res://assets/sprites/engine_room/extinguisher.png", "pos": Vector2(945, 435), "solid": false, "message": ""},
	{"key": "console_turbine", "name_fa": "کنسول کنترل توربین", "texture": "res://assets/sprites/engine_room/console_turbine.png", "pos": Vector2(878, 472), "solid": true, "message": "کنسول توربین: بلور سوپرمتر ناپایدار می‌درخشد. لاگ آخر مهندس: «نور ناهنجاری همه‌چیز را از کار انداخت...»"},
	{"key": "locker_tool_b", "name_fa": "کمد ابزار مهندسی", "texture": "res://assets/sprites/engine_room/locker_tool.png", "pos": Vector2(716, 462), "solid": true, "message": ""},
	{"key": "locker_atmos", "name_fa": "کمد تجهیزات جوی", "texture": "res://assets/sprites/engine_room/locker_atmos.png", "pos": Vector2(716, 492), "solid": true, "message": ""},
	{"key": "locker_tool", "name_fa": "کمد ابزار مهندسی", "texture": "res://assets/sprites/engine_room/locker_tool.png", "pos": Vector2(716, 522), "solid": true, "message": ""},
	{"key": "locker_atmos_b", "name_fa": "کمد تجهیزات جوی", "texture": "res://assets/sprites/engine_room/locker_atmos.png", "pos": Vector2(716, 545), "solid": true, "message": ""},
	{"key": "turbine_a", "name_fa": "توربین نیروگاه", "texture": "res://assets/sprites/engine_room/turbine.png", "pos": Vector2(745, 468), "solid": true, "message": ""},
	{"key": "turbine_rotor", "name_fa": "روتور توربین", "texture": "res://assets/sprites/engine_room/turbine_rotor.png", "pos": Vector2(745, 483), "solid": true, "message": ""},
	{"key": "turbine_b", "name_fa": "توربین نیروگاه", "texture": "res://assets/sprites/engine_room/turbine.png", "pos": Vector2(745, 498), "solid": true, "message": ""},
	{"key": "turbine_c", "name_fa": "توربین نیروگاه", "texture": "res://assets/sprites/engine_room/turbine.png", "pos": Vector2(745, 525), "solid": true, "message": ""},
	{"key": "apc_a", "name_fa": "واحد کنترل برق منطقه", "texture": "res://assets/sprites/engine_room/apc.png", "pos": Vector2(745, 452), "solid": false, "message": ""},
	{"key": "console_power", "name_fa": "کنسول مدیریت برق", "texture": "res://assets/sprites/engine_room/console_power.png", "pos": Vector2(772, 456), "solid": true, "message": "مأموریت ۲ — برق اضطراری: شبکهٔ نیروگاه آسیب دیده. با برگشت برق، بخش‌های بیشتری از ORION باز می‌شوند؛ ولی هوش مصنوعی هم کنترل بیشتری می‌گیرد."},
	{"key": "console_atmos", "name_fa": "کنسول کنترل جو", "texture": "res://assets/sprites/engine_room/console_atmos.png", "pos": Vector2(772, 482), "solid": true, "message": ""},
	{"key": "console_alert", "name_fa": "کنسول هشدار", "texture": "res://assets/sprites/engine_room/console_alert.png", "pos": Vector2(772, 508), "solid": true, "message": ""},
	{"key": "chair_a", "name_fa": "صندلی اپراتور", "texture": "res://assets/sprites/engine_room/chair.png", "pos": Vector2(772, 530), "solid": false, "message": ""},
	{"key": "toolbox_a", "name_fa": "جعبه‌ابزار مهندسی", "texture": "res://assets/sprites/engine_room/toolbox.png", "pos": Vector2(758, 545), "solid": false, "message": ""},
	{"key": "sign_engine", "name_fa": "تابلوی نیروگاه", "texture": "res://assets/sprites/engine_room/sign_engine.png", "pos": Vector2(800, 452), "solid": false, "message": ""},
	{"key": "status_west", "name_fa": "نمایشگر وضعیت", "texture": "res://assets/sprites/engine_room/status_display.png", "pos": Vector2(730, 445), "solid": false, "message": ""},
	{"key": "alarm_west", "name_fa": "آژیر خطر", "texture": "res://assets/sprites/engine_room/alarm.png", "pos": Vector2(712, 478), "solid": false, "message": ""},
	{"key": "extinguisher_west", "name_fa": "کپسول آتش‌نشانی", "texture": "res://assets/sprites/engine_room/extinguisher.png", "pos": Vector2(712, 508), "solid": false, "message": ""},
	{"key": "vent_west", "name_fa": "دریچهٔ تهویه", "texture": "res://assets/sprites/engine_room/vent.png", "pos": Vector2(730, 535), "solid": false, "message": ""},
	{"key": "light_west", "name_fa": "چراغ نیروگاه", "texture": "res://assets/sprites/engine_room/light_tube.png", "pos": Vector2(745, 447), "solid": false, "message": ""},
	{"key": "teg_a", "name_fa": "ژنراتور ترموالکتریک", "texture": "res://assets/sprites/engine_room/teg.png", "pos": Vector2(795, 482), "solid": true, "message": ""},
	{"key": "teg_b", "name_fa": "ژنراتور ترموالکتریک", "texture": "res://assets/sprites/engine_room/teg.png", "pos": Vector2(795, 508), "solid": true, "message": ""},
	{"key": "teg_c", "name_fa": "ژنراتور ترموالکتریک", "texture": "res://assets/sprites/engine_room/teg.png", "pos": Vector2(795, 534), "solid": true, "message": ""},
	{"key": "cell_charger_b", "name_fa": "شارژر باتری", "texture": "res://assets/sprites/engine_room/cell_charger.png", "pos": Vector2(772, 552), "solid": true, "message": ""},
	{"key": "toolbox_c", "name_fa": "جعبه‌ابزار مهندسی", "texture": "res://assets/sprites/engine_room/toolbox.png", "pos": Vector2(795, 556), "solid": false, "message": ""},
	{"key": "chair_b", "name_fa": "صندلی اپراتور", "texture": "res://assets/sprites/engine_room/chair.png", "pos": Vector2(760, 470), "solid": false, "message": ""},
	{"key": "canister_plasma", "name_fa": "مخزن پلاسما", "texture": "res://assets/sprites/engine_room/canister_plasma.png", "pos": Vector2(735, 552), "solid": true, "message": ""},
	{"key": "canister_oxygen", "name_fa": "مخزن اکسیژن", "texture": "res://assets/sprites/engine_room/canister_oxygen.png", "pos": Vector2(755, 552), "solid": true, "message": ""},
	{"key": "canister_emergency", "name_fa": "مخزن اضطراری مهندسی", "texture": "res://assets/sprites/engine_room/canister_emergency.png", "pos": Vector2(775, 552), "solid": true, "message": ""},
	{"key": "canister_plasma_b", "name_fa": "مخزن پلاسما", "texture": "res://assets/sprites/engine_room/canister_plasma.png", "pos": Vector2(800, 568), "solid": true, "message": ""},
	{"key": "canister_oxygen_b", "name_fa": "مخزن اکسیژن", "texture": "res://assets/sprites/engine_room/canister_oxygen.png", "pos": Vector2(820, 570), "solid": true, "message": ""},
	{"key": "cell_charger", "name_fa": "شارژر باتری", "texture": "res://assets/sprites/engine_room/cell_charger.png", "pos": Vector2(845, 570), "solid": true, "message": ""},
	{"key": "crate_c", "name_fa": "جعبهٔ تجهیزات مهندسی", "texture": "res://assets/sprites/engine_room/crate_engi.png", "pos": Vector2(876, 562), "solid": true, "message": ""},
	{"key": "crate_a", "name_fa": "جعبهٔ تجهیزات مهندسی", "texture": "res://assets/sprites/engine_room/crate_engi.png", "pos": Vector2(902, 558), "solid": true, "message": ""},
	{"key": "crate_b", "name_fa": "جعبهٔ تجهیزات مهندسی", "texture": "res://assets/sprites/engine_room/crate_engi.png", "pos": Vector2(928, 552), "solid": true, "message": ""},
	{"key": "toolbox_b", "name_fa": "جعبه‌ابزار مهندسی", "texture": "res://assets/sprites/engine_room/toolbox.png", "pos": Vector2(860, 552), "solid": false, "message": ""},
	{"key": "vent_south", "name_fa": "دریچهٔ تهویه", "texture": "res://assets/sprites/engine_room/vent.png", "pos": Vector2(735, 535), "solid": false, "message": ""},
	{"key": "light_south", "name_fa": "چراغ نیروگاه", "texture": "res://assets/sprites/engine_room/light_tube.png", "pos": Vector2(830, 548), "solid": false, "message": ""},
	{"key": "gravity_gen", "name_fa": "ژنراتور گرانش", "texture": "res://assets/sprites/engine_room/gravity_gen.png", "pos": Vector2(932, 512), "solid": true, "message": ""},
	{"key": "teg_d", "name_fa": "ژنراتور ترموالکتریک", "texture": "res://assets/sprites/engine_room/teg.png", "pos": Vector2(938, 542), "solid": true, "message": ""},
	{"key": "canister_emergency_b", "name_fa": "مخزن اضطراری مهندسی", "texture": "res://assets/sprites/engine_room/canister_emergency.png", "pos": Vector2(912, 530), "solid": true, "message": ""},
	{"key": "crate_d", "name_fa": "جعبهٔ تجهیزات مهندسی", "texture": "res://assets/sprites/engine_room/crate_engi.png", "pos": Vector2(912, 555), "solid": true, "message": ""},
	{"key": "apc_b", "name_fa": "واحد کنترل برق منطقه", "texture": "res://assets/sprites/engine_room/apc.png", "pos": Vector2(945, 497), "solid": false, "message": ""},
	{"key": "apc_c", "name_fa": "واحد کنترل برق منطقه", "texture": "res://assets/sprites/engine_room/apc.png", "pos": Vector2(905, 500), "solid": false, "message": ""},
	{"key": "status_east", "name_fa": "نمایشگر وضعیت", "texture": "res://assets/sprites/engine_room/status_display.png", "pos": Vector2(940, 465), "solid": false, "message": ""},
	{"key": "alarm_east", "name_fa": "آژیر خطر", "texture": "res://assets/sprites/engine_room/alarm.png", "pos": Vector2(945, 525), "solid": false, "message": ""},
	{"key": "extinguisher_east", "name_fa": "کپسول آتش‌نشانی", "texture": "res://assets/sprites/engine_room/extinguisher.png", "pos": Vector2(905, 478), "solid": false, "message": ""},
	{"key": "vent_east", "name_fa": "دریچهٔ تهویه", "texture": "res://assets/sprites/engine_room/vent.png", "pos": Vector2(920, 495), "solid": false, "message": ""},
	{"key": "light_east", "name_fa": "چراغ نیروگاه", "texture": "res://assets/sprites/engine_room/light_tube.png", "pos": Vector2(930, 530), "solid": false, "message": ""},
	{"key": "chair_c", "name_fa": "صندلی اپراتور", "texture": "res://assets/sprites/engine_room/chair.png", "pos": Vector2(895, 520), "solid": false, "message": ""},
	{"key": "toolbox_d", "name_fa": "جعبه‌ابزار مهندسی", "texture": "res://assets/sprites/engine_room/toolbox.png", "pos": Vector2(895, 540), "solid": false, "message": ""},
	{"key": "cable_s0", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(730, 545), "solid": false, "message": ""},
	{"key": "cable_s1", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(745, 545), "solid": false, "message": ""},
	{"key": "cable_s2", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(760, 545), "solid": false, "message": ""},
	{"key": "cable_s3", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(775, 545), "solid": false, "message": ""},
	{"key": "cable_s4", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(790, 545), "solid": false, "message": ""},
	{"key": "cable_s5", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(805, 545), "solid": false, "message": ""},
	{"key": "cable_s6", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(820, 545), "solid": false, "message": ""},
	{"key": "cable_s7", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(835, 545), "solid": false, "message": ""},
	{"key": "cable_s8", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(850, 545), "solid": false, "message": ""},
	{"key": "cable_s9", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(865, 545), "solid": false, "message": ""},
	{"key": "cable_s10", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(880, 545), "solid": false, "message": ""},
	{"key": "cable_s11", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(895, 545), "solid": false, "message": ""},
	{"key": "cable_s12", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(910, 545), "solid": false, "message": ""},
	{"key": "cable_s13", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(925, 545), "solid": false, "message": ""},
	{"key": "cable_s14", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(940, 545), "solid": false, "message": ""},
	{"key": "cable_w0", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(728, 455), "solid": false, "message": ""},
	{"key": "cable_w1", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(728, 470), "solid": false, "message": ""},
	{"key": "cable_w2", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(728, 485), "solid": false, "message": ""},
	{"key": "cable_w3", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(728, 500), "solid": false, "message": ""},
	{"key": "cable_w4", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(728, 515), "solid": false, "message": ""},
	{"key": "cable_w5", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(728, 530), "solid": false, "message": ""},
	{"key": "cable_e0", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(900, 455), "solid": false, "message": ""},
	{"key": "cable_e1", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(900, 470), "solid": false, "message": ""},
	{"key": "cable_e2", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(900, 485), "solid": false, "message": ""},
	{"key": "cable_e3", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(900, 500), "solid": false, "message": ""},
	{"key": "cable_e4", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(900, 515), "solid": false, "message": ""},
	{"key": "cable_n0", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(855, 462), "solid": false, "message": ""},
	{"key": "cable_n1", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(870, 462), "solid": false, "message": ""},
	{"key": "cable_n2", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(885, 462), "solid": false, "message": ""},
	{"key": "cable_n3", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(900, 462), "solid": false, "message": ""},
	{"key": "cable_n4", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(915, 462), "solid": false, "message": ""},
	{"key": "cable_n5", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(930, 462), "solid": false, "message": ""},
	{"key": "teg_e", "name_fa": "ژنراتور ترموالکتریک", "texture": "res://assets/sprites/engine_room/teg.png", "pos": Vector2(860, 500), "solid": true, "message": ""},
	{"key": "teg_f", "name_fa": "ژنراتور ترموالکتریک", "texture": "res://assets/sprites/engine_room/teg.png", "pos": Vector2(860, 526), "solid": true, "message": ""},
	{"key": "console_atmos_b", "name_fa": "کنسول کنترل جو", "texture": "res://assets/sprites/engine_room/console_atmos.png", "pos": Vector2(860, 474), "solid": true, "message": ""},
	{"key": "crate_e", "name_fa": "جعبهٔ تجهیزات مهندسی", "texture": "res://assets/sprites/engine_room/crate_engi.png", "pos": Vector2(800, 470), "solid": true, "message": ""},
	{"key": "crate_f", "name_fa": "جعبهٔ تجهیزات مهندسی", "texture": "res://assets/sprites/engine_room/crate_engi.png", "pos": Vector2(800, 496), "solid": true, "message": ""},
	{"key": "canister_plasma_c", "name_fa": "مخزن پلاسما", "texture": "res://assets/sprites/engine_room/canister_plasma.png", "pos": Vector2(885, 545), "solid": true, "message": ""},
	{"key": "cell_charger_c", "name_fa": "شارژر باتری", "texture": "res://assets/sprites/engine_room/cell_charger.png", "pos": Vector2(885, 520), "solid": true, "message": ""},
	{"key": "chair_d", "name_fa": "صندلی اپراتور", "texture": "res://assets/sprites/engine_room/chair.png", "pos": Vector2(845, 485), "solid": false, "message": ""},
	{"key": "toolbox_e", "name_fa": "جعبه‌ابزار مهندسی", "texture": "res://assets/sprites/engine_room/toolbox.png", "pos": Vector2(845, 540), "solid": false, "message": ""},
	{"key": "vent_centre", "name_fa": "دریچهٔ تهویه", "texture": "res://assets/sprites/engine_room/vent.png", "pos": Vector2(829, 530), "solid": false, "message": ""},
	{"key": "light_centre", "name_fa": "چراغ نیروگاه", "texture": "res://assets/sprites/engine_room/light_tube.png", "pos": Vector2(829, 470), "solid": false, "message": ""},
	{"key": "cable_m0", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(745, 515), "solid": false, "message": ""},
	{"key": "cable_m1", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(760, 515), "solid": false, "message": ""},
	{"key": "cable_m2", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(775, 515), "solid": false, "message": ""},
	{"key": "cable_m3", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(790, 515), "solid": false, "message": ""},
	{"key": "cable_m4", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(805, 515), "solid": false, "message": ""},
	{"key": "cable_m5", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(820, 515), "solid": false, "message": ""},
	{"key": "cable_m6", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(835, 515), "solid": false, "message": ""},
	{"key": "cable_m7", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(850, 515), "solid": false, "message": ""},
	{"key": "cable_m8", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(865, 515), "solid": false, "message": ""},
	{"key": "cable_m9", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(880, 515), "solid": false, "message": ""},
	{"key": "cable_m10", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(895, 515), "solid": false, "message": ""},
	{"key": "cable_m11", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(910, 515), "solid": false, "message": ""},
	{"key": "cable_m12", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_h.png", "pos": Vector2(925, 515), "solid": false, "message": ""},
	{"key": "cable_c0", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(815, 470), "solid": false, "message": ""},
	{"key": "cable_c1", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(815, 485), "solid": false, "message": ""},
	{"key": "cable_c2", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(815, 500), "solid": false, "message": ""},
	{"key": "cable_c3", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(815, 515), "solid": false, "message": ""},
	{"key": "cable_c4", "name_fa": "کابل برق", "texture": "res://assets/sprites/engine_room/cable_v.png", "pos": Vector2(815, 530), "solid": false, "message": ""},
]
