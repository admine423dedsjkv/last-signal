extends RefCounted
## Last Signal — engine_room (نیروگاه) prop layout (2027-01-01).
##
## Absolute separation: this data belongs to engine_room alone.
## Positions are IMAGE px (1280x720 ship map); the room script
## multiplies by MAP_SCALE (3.0) to get world px, exactly like
## ship_map_data_engine_room.gd. Sprite scale matches the medbay
## precedent: 0.6 for 32px SS13 sprites.
##
## Art: extracted from the SPLURT library in assets/splurt/
## (AGPL-3.0, see assets/splurt/README.md) with tools/extract_dmi.py.
## Source .dmi + icon_state per texture:
##   turbine.png          icons/obj/machines/engine/turbine.dmi        'outlet_off' dir 0
##   turbine_rotor.png    icons/obj/machines/engine/turbine.dmi        'core_rotor'
##   apc.png              modular_skyrat/modules/aesthetics/apc/icons/apc.dmi 'apco3-0'
##   toolbox.png          icons/obj/storage/toolbox.dmi                 'yellow'
##   supermatter.png      icons/obj/machines/engine/supermatter.dmi    'sm'
##   tesla_coil.png       icons/obj/machines/engine/tesla_coil.dmi     'coil1'
##   grounding_rod.png    icons/obj/machines/engine/tesla_coil.dmi     'grounding_rod1'
##   gravity_gen.png      icons/obj/machines/gravity_generator.dmi     'on_5'
##   console_power.png    icons/obj/machines/computer.dmi              'power'
##   console_turbine.png  icons/obj/machines/computer.dmi              'turbinecomp'
##   cell_charger.png     icons/obj/machines/cell_charger.dmi          'ccharger'
##   canister_plasma.png  icons/obj/canisters.dmi                      'plasma'
##   canister_oxygen.png  icons/obj/canisters.dmi                      'oxygen'
##   canister_emergency.png icons/obj/canisters.dmi                    'emergency_engi'
##   locker_tool.png      icons/obj/storage/closet.dmi                 'emergency'
##   locker_atmos.png     icons/obj/storage/closet.dmi                 'atmos'
##   crate_engi.png       icons/obj/storage/crates.dmi                 'engi_crate'
##   sign_engine.png      icons/obj/signs.dmi                          'engine'
##   sign_radiation.png   icons/obj/signs.dmi                          'radiation'

const PROP_SCALE := 0.6
const CELL := 32

## Each prop: key, Persian name, texture, image-px position, solid,
## and an optional Persian interact message ("" = not interactable).
const PROPS := [
	{"key": "supermatter", "name_fa": "بلور سوپرمتر", "texture": "res://assets/sprites/engine_room/supermatter.png", "pos": Vector2(912, 435), "solid": true, "message": ""},
	{"key": "tesla_coil", "name_fa": "سیم‌پیچ تسلا", "texture": "res://assets/sprites/engine_room/tesla_coil.png", "pos": Vector2(938, 452), "solid": true, "message": ""},
	{"key": "grounding_rod", "name_fa": "میلهٔ اتصال زمین", "texture": "res://assets/sprites/engine_room/grounding_rod.png", "pos": Vector2(888, 455), "solid": true, "message": ""},
	{"key": "sign_radiation", "name_fa": "تابلوی خطر تشعشع", "texture": "res://assets/sprites/engine_room/sign_radiation.png", "pos": Vector2(908, 414), "solid": false, "message": ""},
	{"key": "turbine_a", "name_fa": "توربین نیروگاه", "texture": "res://assets/sprites/engine_room/turbine.png", "pos": Vector2(745, 468), "solid": true, "message": ""},
	{"key": "turbine_b", "name_fa": "توربین نیروگاه", "texture": "res://assets/sprites/engine_room/turbine.png", "pos": Vector2(745, 498), "solid": true, "message": ""},
	{"key": "locker_atmos", "name_fa": "کمد تجهیزات جوی", "texture": "res://assets/sprites/engine_room/locker_atmos.png", "pos": Vector2(716, 492), "solid": true, "message": ""},
	{"key": "locker_tool", "name_fa": "کمد ابزار مهندسی", "texture": "res://assets/sprites/engine_room/locker_tool.png", "pos": Vector2(716, 522), "solid": true, "message": ""},
	{"key": "console_power", "name_fa": "کنسول مدیریت برق", "texture": "res://assets/sprites/engine_room/console_power.png", "pos": Vector2(772, 456), "solid": true, "message": "مأموریت ۲ — برق اضطراری: شبکهٔ نیروگاه آسیب دیده. با برگشت برق، بخش‌های بیشتری از ORION باز می‌شوند؛ ولی هوش مصنوعی هم کنترل بیشتری می‌گیرد."},
	{"key": "console_turbine", "name_fa": "کنسول کنترل توربین", "texture": "res://assets/sprites/engine_room/console_turbine.png", "pos": Vector2(878, 472), "solid": true, "message": "کنسول توربین: بلور سوپرمتر ناپایدار می‌درخشد. لاگ آخر مهندس: «نور ناهنجاری همه‌چیز را از کار انداخت...»"},
	{"key": "gravity_gen", "name_fa": "ژنراتور گرانش", "texture": "res://assets/sprites/engine_room/gravity_gen.png", "pos": Vector2(932, 512), "solid": true, "message": ""},
	{"key": "canister_plasma", "name_fa": "مخزن پلاسما", "texture": "res://assets/sprites/engine_room/canister_plasma.png", "pos": Vector2(735, 546), "solid": true, "message": ""},
	{"key": "canister_oxygen", "name_fa": "مخزن اکسیژن", "texture": "res://assets/sprites/engine_room/canister_oxygen.png", "pos": Vector2(755, 546), "solid": true, "message": ""},
	{"key": "canister_emergency", "name_fa": "مخزن اضطراری مهندسی", "texture": "res://assets/sprites/engine_room/canister_emergency.png", "pos": Vector2(775, 546), "solid": true, "message": ""},
	{"key": "cell_charger", "name_fa": "شارژر باتری", "texture": "res://assets/sprites/engine_room/cell_charger.png", "pos": Vector2(820, 552), "solid": true, "message": ""},
	{"key": "crate_a", "name_fa": "جعبهٔ تجهیزات مهندسی", "texture": "res://assets/sprites/engine_room/crate_engi.png", "pos": Vector2(902, 550), "solid": true, "message": ""},
	{"key": "crate_b", "name_fa": "جعبهٔ تجهیزات مهندسی", "texture": "res://assets/sprites/engine_room/crate_engi.png", "pos": Vector2(928, 550), "solid": true, "message": ""},
	{"key": "sign_engine", "name_fa": "تابلوی نیروگاه", "texture": "res://assets/sprites/engine_room/sign_engine.png", "pos": Vector2(800, 452), "solid": false, "message": ""},
	{"key": "turbine_rotor", "name_fa": "روتور توربین", "texture": "res://assets/sprites/engine_room/turbine_rotor.png", "pos": Vector2(745, 483), "solid": true, "message": ""},
	{"key": "tesla_coil_b", "name_fa": "سیم‌پیچ تسلا", "texture": "res://assets/sprites/engine_room/tesla_coil.png", "pos": Vector2(938, 482), "solid": true, "message": ""},
	{"key": "grounding_rod_b", "name_fa": "میلهٔ اتصال زمین", "texture": "res://assets/sprites/engine_room/grounding_rod.png", "pos": Vector2(932, 425), "solid": true, "message": ""},
	{"key": "apc_a", "name_fa": "واحد کنترل برق منطقه", "texture": "res://assets/sprites/engine_room/apc.png", "pos": Vector2(745, 452), "solid": false, "message": ""},
	{"key": "apc_b", "name_fa": "واحد کنترل برق منطقه", "texture": "res://assets/sprites/engine_room/apc.png", "pos": Vector2(932, 492), "solid": false, "message": ""},
	{"key": "toolbox_a", "name_fa": "جعبه‌ابزار مهندسی", "texture": "res://assets/sprites/engine_room/toolbox.png", "pos": Vector2(765, 483), "solid": false, "message": ""},
	{"key": "toolbox_b", "name_fa": "جعبه‌ابزار مهندسی", "texture": "res://assets/sprites/engine_room/toolbox.png", "pos": Vector2(860, 552), "solid": false, "message": ""},
	{"key": "canister_plasma_b", "name_fa": "مخزن پلاسما", "texture": "res://assets/sprites/engine_room/canister_plasma.png", "pos": Vector2(795, 546), "solid": true, "message": ""},
	{"key": "crate_c", "name_fa": "جعبهٔ تجهیزات مهندسی", "texture": "res://assets/sprites/engine_room/crate_engi.png", "pos": Vector2(876, 550), "solid": true, "message": ""},
	{"key": "locker_tool_b", "name_fa": "کمد ابزار مهندسی", "texture": "res://assets/sprites/engine_room/locker_tool.png", "pos": Vector2(716, 462), "solid": true, "message": ""},
]
