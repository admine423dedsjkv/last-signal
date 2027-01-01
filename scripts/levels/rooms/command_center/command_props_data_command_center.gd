extends RefCounted
## Last Signal — command_center props (کنترل مرکزی), furnished 2027-01-01.
##
## Absolute separation: this data belongs to command_center only; the
## room script in this folder builds it. Sprites are shared art under
## assets/sprites/command_center/, extracted from the SPLURT .dmi
## library in assets/splurt/ (AGPL-3.0, see assets/splurt/README.md)
## with tools/extract_dmi.py; the source .dmi + icon_state for every
## texture is noted next to its entry below.
##
## Positions are IMAGE px (1280x720 ship map), like ship_map_data;
## the room script multiplies by MAP_SCALE (3.0). Sprite scale 1.2
## (upgraded 2027-01-01 after user feedback: bigger props, real
## floor, denser bridge copied/adapted from the BoxStation bridge
## crop /area/station/command/bridge x102-124 y133-139). Every position was verified
## inside the room floor polygon, clear of the spawn (830, 242) and
## of both doorways (704, 248) and (835, 322).
##
## Console/computer sprites are real-cell composites: the
## modular_console.dmi 'console' base with the named screen state
## composited over it (the screen states alone are overlays).
##
## Entry fields: key, name_fa, texture, pos (image px), solid, and
## optionally interact_label + message (interactable console), or
## is_transmit_console for the emergency transmitter. The transmit
## console sits at the canonical (820, 230) image px = world
## (2460, 690), where the original level_01 put it.

const PROP_SCALE := 1.2

const PROPS := [
	# --- Hero piece: emergency transmit console, room centre-north.
	# Source: assets/splurt/icons/obj/machines/computer.dmi state 'comm'
	{
		"key": "transmit_console", "name_fa": "کنسول ارسال سیگنال اضطراری",
		"texture": "res://assets/sprites/command_center/transmit_console.png",
		"pos": Vector2(820, 230), "solid": true,
		"is_transmit_console": true,
		"interact_label": "ارسال سیگنال اضطراری",
		"message": "مأموریت ۵ — آخرین سیگنال: فرستندهٔ اضطراری ORION. هوش مصنوعی قبل از خاموشی هشدار داد: «اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن.»",
	},
	# --- North console row.
	# Source: assets/splurt/icons/obj/machines/modular_console.dmi state 'command'
	{
		"key": "command_console", "name_fa": "کنسول فرماندهی",
		"texture": "res://assets/sprites/command_center/command_console.png",
		"pos": Vector2(770, 188), "solid": true,
		"interact_label": "استفاده از کنسول فرماندهی",
		"message": "کنسول فرماندهی: بیشتر سیستم‌های ORION خاموش‌اند. هیچ اثری از خدمه نیست؛ فقط پیام‌های نامفهوم هوش مصنوعی مرکزی تکرار می‌شوند.",
	},
	# Source: assets/splurt/icons/obj/machines/modular_console.dmi state 'cameras'
	{
		"key": "cameras_console", "name_fa": "کنسول دوربین‌ها",
		"texture": "res://assets/sprites/command_center/cameras_console.png",
		"pos": Vector2(800, 188), "solid": true,
	},
	# Source: assets/splurt/icons/obj/machines/modular_console.dmi state 'security'
	{
		"key": "security_console", "name_fa": "کنسول امنیت",
		"texture": "res://assets/sprites/command_center/security_console.png",
		"pos": Vector2(860, 188), "solid": true,
		"interact_label": "استفاده از کنسول امنیت",
		"message": "کنسول امنیت: ربات کاوشگر تحت کنترل هوش مصنوعی است و در سفینه گشت می‌زند. نزدیکش نشو.",
	},
	# Source: assets/splurt/icons/obj/machines/status_display.dmi state 'greenalert'
	{
		"key": "status_display", "name_fa": "نمایشگر وضعیت ایستگاه",
		"texture": "res://assets/sprites/command_center/status_display.png",
		"pos": Vector2(830, 172), "solid": false,
	},
	# Source: assets/splurt/icons/obj/fluff/flags.dmi state 'flag_nt'
	{
		"key": "flag_west", "name_fa": "پرچم ایستگاه",
		"texture": "res://assets/sprites/command_center/flag_nt.png",
		"pos": Vector2(740, 195), "solid": false,
	},
	{
		"key": "flag_east", "name_fa": "پرچم ایستگاه",
		"texture": "res://assets/sprites/command_center/flag_nt.png",
		"pos": Vector2(915, 195), "solid": false,
	},
	# --- Centre-east holotable.
	# Source: assets/splurt/icons/obj/machines/minimap_table.dmi state 'idle' (64x32)
	{
		"key": "holotable", "name_fa": "میز هولوگرام نقشهٔ ایستگاه",
		"texture": "res://assets/sprites/command_center/holotable.png",
		"pos": Vector2(890, 232), "solid": true,
	},
	# --- Chairs (decor, walk-over).
	# Source: assets/splurt/icons/obj/chairs.dmi state 'officechair_dark'
	{
		"key": "command_chair", "name_fa": "صندلی فرمانده",
		"texture": "res://assets/sprites/command_center/command_chair.png",
		"pos": Vector2(806, 248), "solid": false,
	},
	# Source: assets/splurt/icons/obj/chairs.dmi state 'officechair_white'
	{
		"key": "office_chair_west", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(770, 205), "solid": false,
	},
	{
		"key": "office_chair_east", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(860, 205), "solid": false,
	},
	# --- West and south computer row.
	# Source: assets/splurt/icons/obj/machines/computer.dmi state 'crew'
	{
		"key": "crew_computer", "name_fa": "رایانهٔ خدمه",
		"texture": "res://assets/sprites/command_center/crew_computer.png",
		"pos": Vector2(730, 218), "solid": true,
	},
	# Source: assets/splurt/icons/obj/machines/computer.dmi state 'power'
	{
		"key": "power_computer", "name_fa": "رایانهٔ برق ایستگاه",
		"texture": "res://assets/sprites/command_center/power_computer.png",
		"pos": Vector2(780, 298), "solid": true,
	},
	# Source: assets/splurt/icons/obj/machines/computer.dmi state 'shuttle'
	{
		"key": "shuttle_computer", "name_fa": "رایانهٔ شاتل نجات",
		"texture": "res://assets/sprites/command_center/shuttle_computer.png",
		"pos": Vector2(868, 298), "solid": true,
	},
	# --- East lobe: telecomms relay + rack.
	# Source: assets/splurt/icons/obj/machines/telecomms.dmi state 'relay'
	{
		"key": "telecomms_relay", "name_fa": "رلهٔ مخابراتی",
		"texture": "res://assets/sprites/command_center/telecomms_relay.png",
		"pos": Vector2(978, 238), "solid": true,
	},
	# Source: assets/splurt/modular_skyrat/modules/aesthetics/rack/icons/rack.dmi state 'rack'
	{
		"key": "rack_east", "name_fa": "قفسهٔ تجهیزات",
		"texture": "res://assets/sprites/command_center/rack.png",
		"pos": Vector2(978, 262), "solid": true,
	},
	{
		"key": "rack_west", "name_fa": "قفسهٔ تجهیزات",
		"texture": "res://assets/sprites/command_center/rack.png",
		"pos": Vector2(745, 268), "solid": true,
	},
	# Source: assets/splurt/icons/obj/storage/closet.dmi state 'secure' (32x48)
	{
		"key": "secure_locker", "name_fa": "کمد امنیتی",
		"texture": "res://assets/sprites/command_center/secure_locker.png",
		"pos": Vector2(918, 272), "solid": true,
	},
	# --- Plants (decor).
	# Source: assets/splurt/icons/obj/fluff/flora/plants.dmi state 'plant-01'
	{
		"key": "plant_southwest", "name_fa": "گلدان",
		"texture": "res://assets/sprites/command_center/plant.png",
		"pos": Vector2(765, 285), "solid": false,
	},
	{
		"key": "plant_northeast", "name_fa": "گلدان",
		"texture": "res://assets/sprites/command_center/plant.png",
		"pos": Vector2(935, 215), "solid": false,
	},
	# --- Second placements: console banks and seating rows (same
	# sprites/sources as above, clustered so the big room reads as a
	# staffed command deck rather than scattered single props).
	{
		"key": "command_console_2", "name_fa": "کنسول فرماندهی",
		"texture": "res://assets/sprites/command_center/command_console.png",
		"pos": Vector2(785, 188), "solid": true,
	},
	{
		"key": "cameras_console_2", "name_fa": "کنسول دوربین‌ها",
		"texture": "res://assets/sprites/command_center/cameras_console.png",
		"pos": Vector2(815, 188), "solid": true,
	},
	{
		"key": "command_console_3", "name_fa": "کنسول فرماندهی",
		"texture": "res://assets/sprites/command_center/command_console.png",
		"pos": Vector2(845, 188), "solid": true,
	},
	{
		"key": "office_chair_3", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(785, 205), "solid": false,
	},
	{
		"key": "office_chair_4", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(845, 205), "solid": false,
	},
	{
		"key": "holotable_chair_west", "name_fa": "صندلی میز هولوگرام",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(875, 248), "solid": false,
	},
	{
		"key": "holotable_chair_east", "name_fa": "صندلی میز هولوگرام",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(905, 248), "solid": false,
	},
	{
		"key": "crew_computer_2", "name_fa": "رایانهٔ خدمه",
		"texture": "res://assets/sprites/command_center/crew_computer.png",
		"pos": Vector2(730, 200), "solid": true,
	},
	{
		"key": "rack_west_2", "name_fa": "قفسهٔ تجهیزات",
		"texture": "res://assets/sprites/command_center/rack.png",
		"pos": Vector2(730, 236), "solid": true,
	},
	{
		"key": "power_computer_2", "name_fa": "رایانهٔ برق ایستگاه",
		"texture": "res://assets/sprites/command_center/power_computer.png",
		"pos": Vector2(795, 298), "solid": true,
	},
	{
		"key": "shuttle_computer_2", "name_fa": "رایانهٔ شاتل نجات",
		"texture": "res://assets/sprites/command_center/shuttle_computer.png",
		"pos": Vector2(853, 298), "solid": true,
	},
	{
		"key": "telecomms_relay_2", "name_fa": "رلهٔ مخابراتی",
		"texture": "res://assets/sprites/command_center/telecomms_relay.png",
		"pos": Vector2(978, 214), "solid": true,
	},
	{
		"key": "secure_locker_2", "name_fa": "کمد امنیتی",
		"texture": "res://assets/sprites/command_center/secure_locker.png",
		"pos": Vector2(933, 272), "solid": true,
	},
	{
		"key": "plant_east", "name_fa": "گلدان",
		"texture": "res://assets/sprites/command_center/plant.png",
		"pos": Vector2(960, 262), "solid": false,
	},
	{
		"key": "plant_northwest", "name_fa": "گلدان",
		"texture": "res://assets/sprites/command_center/plant.png",
		"pos": Vector2(720, 195), "solid": false,
	},
	# --- Densified bridge (2027-01-01): console banks, seating rows,
	# meeting tables, cable runs, lights/signs/posters, east-lobe racks.
	# New sprite sources: fancy_table.dmi 'fancy_table-0', layer_cable.dmi
	# 'l1-4-8', lighting.dmi 'tube', signs.dmi 'security'/'evac',
	# poster.dmi 'the_owl', wallmounts.dmi 'extinguisher' (all under
	# assets/splurt/icons/obj/); reused sprites keep sources noted above.
	{
		"key": "status_display_2", "name_fa": "نمایشگر وضعیت ایستگاه",
		"texture": "res://assets/sprites/command_center/status_display.png",
		"pos": Vector2(755, 170), "solid": false,
	},
	{
		"key": "status_display_3", "name_fa": "نمایشگر وضعیت ایستگاه",
		"texture": "res://assets/sprites/command_center/status_display.png",
		"pos": Vector2(785, 170), "solid": false,
	},
	{
		"key": "status_display_4", "name_fa": "نمایشگر وضعیت ایستگاه",
		"texture": "res://assets/sprites/command_center/status_display.png",
		"pos": Vector2(845, 170), "solid": false,
	},
	{
		"key": "status_display_5", "name_fa": "نمایشگر وضعیت ایستگاه",
		"texture": "res://assets/sprites/command_center/status_display.png",
		"pos": Vector2(875, 170), "solid": false,
	},
	{
		"key": "status_display_6", "name_fa": "نمایشگر وضعیت ایستگاه",
		"texture": "res://assets/sprites/command_center/status_display.png",
		"pos": Vector2(905, 170), "solid": false,
	},
	{
		"key": "wall_light_north_1", "name_fa": "چراغ دیواری",
		"texture": "res://assets/sprites/command_center/wall_light.png",
		"pos": Vector2(765, 168), "solid": false,
	},
	{
		"key": "wall_light_north_2", "name_fa": "چراغ دیواری",
		"texture": "res://assets/sprites/command_center/wall_light.png",
		"pos": Vector2(800, 168), "solid": false,
	},
	{
		"key": "wall_light_north_3", "name_fa": "چراغ دیواری",
		"texture": "res://assets/sprites/command_center/wall_light.png",
		"pos": Vector2(860, 168), "solid": false,
	},
	{
		"key": "wall_light_north_4", "name_fa": "چراغ دیواری",
		"texture": "res://assets/sprites/command_center/wall_light.png",
		"pos": Vector2(895, 168), "solid": false,
	},
	{
		"key": "security_console_2", "name_fa": "کنسول امنیت",
		"texture": "res://assets/sprites/command_center/security_console.png",
		"pos": Vector2(875, 188), "solid": true,
	},
	{
		"key": "cameras_console_3", "name_fa": "کنسول دوربین‌ها",
		"texture": "res://assets/sprites/command_center/cameras_console.png",
		"pos": Vector2(890, 188), "solid": true,
	},
	{
		"key": "command_console_4", "name_fa": "کنسول فرماندهی",
		"texture": "res://assets/sprites/command_center/command_console.png",
		"pos": Vector2(905, 188), "solid": true,
	},
	{
		"key": "command_console_5", "name_fa": "کنسول فرماندهی",
		"texture": "res://assets/sprites/command_center/command_console.png",
		"pos": Vector2(920, 188), "solid": true,
	},
	{
		"key": "office_chair_north_1", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(740, 206), "solid": false,
	},
	{
		"key": "office_chair_north_2", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(755, 206), "solid": false,
	},
	{
		"key": "office_chair_north_3", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(800, 206), "solid": false,
	},
	{
		"key": "office_chair_north_4", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(815, 206), "solid": false,
	},
	{
		"key": "office_chair_north_5", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(875, 206), "solid": false,
	},
	{
		"key": "office_chair_north_6", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(890, 206), "solid": false,
	},
	{
		"key": "office_chair_north_7", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(905, 206), "solid": false,
	},
	{
		"key": "office_chair_north_8", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(920, 206), "solid": false,
	},
	{
		"key": "rack_west_3", "name_fa": "قفسهٔ تجهیزات",
		"texture": "res://assets/sprites/command_center/rack.png",
		"pos": Vector2(718, 222), "solid": true,
	},
	{
		"key": "secure_locker_west", "name_fa": "کمد امنیتی",
		"texture": "res://assets/sprites/command_center/secure_locker.png",
		"pos": Vector2(762, 282), "solid": true,
	},
	{
		"key": "secure_locker_west_2", "name_fa": "کمد امنیتی",
		"texture": "res://assets/sprites/command_center/secure_locker.png",
		"pos": Vector2(762, 268), "solid": true,
	},
	{
		"key": "plant_west", "name_fa": "گلدان",
		"texture": "res://assets/sprites/command_center/plant.png",
		"pos": Vector2(780, 300), "solid": false,
	},
	{
		"key": "south_computer_1", "name_fa": "رایانهٔ کنترل مرکزی",
		"texture": "res://assets/sprites/command_center/crew_computer.png",
		"pos": Vector2(760, 298), "solid": true,
	},
	{
		"key": "south_computer_3", "name_fa": "رایانهٔ کنترل مرکزی",
		"texture": "res://assets/sprites/command_center/shuttle_computer.png",
		"pos": Vector2(810, 298), "solid": true,
	},
	{
		"key": "south_computer_4", "name_fa": "رایانهٔ کنترل مرکزی",
		"texture": "res://assets/sprites/command_center/crew_computer.png",
		"pos": Vector2(825, 298), "solid": true,
	},
	{
		"key": "south_computer_5", "name_fa": "رایانهٔ کنترل مرکزی",
		"texture": "res://assets/sprites/command_center/power_computer.png",
		"pos": Vector2(883, 298), "solid": true,
	},
	{
		"key": "south_computer_6", "name_fa": "رایانهٔ کنترل مرکزی",
		"texture": "res://assets/sprites/command_center/shuttle_computer.png",
		"pos": Vector2(898, 298), "solid": true,
	},
	{
		"key": "office_chair_south_1", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(760, 282), "solid": false,
	},
	{
		"key": "office_chair_south_2", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(795, 282), "solid": false,
	},
	{
		"key": "office_chair_south_3", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(825, 282), "solid": false,
	},
	{
		"key": "office_chair_south_4", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(868, 282), "solid": false,
	},
	{
		"key": "office_chair_south_5", "name_fa": "صندلی اپراتور",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(898, 282), "solid": false,
	},
	{
		"key": "rack_south", "name_fa": "قفسهٔ تجهیزات",
		"texture": "res://assets/sprites/command_center/rack.png",
		"pos": Vector2(913, 298), "solid": true,
	},
	{
		"key": "secure_locker_south", "name_fa": "کمد امنیتی",
		"texture": "res://assets/sprites/command_center/secure_locker.png",
		"pos": Vector2(928, 285), "solid": true,
	},
	{
		"key": "fancy_table_1", "name_fa": "میز جلسهٔ فرماندهی",
		"texture": "res://assets/sprites/command_center/fancy_table.png",
		"pos": Vector2(778, 262), "solid": true,
	},
	{
		"key": "fancy_table_2", "name_fa": "میز جلسهٔ فرماندهی",
		"texture": "res://assets/sprites/command_center/fancy_table.png",
		"pos": Vector2(793, 262), "solid": true,
	},
	{
		"key": "fancy_table_3", "name_fa": "میز جلسهٔ فرماندهی",
		"texture": "res://assets/sprites/command_center/fancy_table.png",
		"pos": Vector2(808, 262), "solid": true,
	},
	{
		"key": "fancy_table_4", "name_fa": "میز جلسهٔ فرماندهی",
		"texture": "res://assets/sprites/command_center/fancy_table.png",
		"pos": Vector2(858, 262), "solid": true,
	},
	{
		"key": "fancy_table_5", "name_fa": "میز جلسهٔ فرماندهی",
		"texture": "res://assets/sprites/command_center/fancy_table.png",
		"pos": Vector2(873, 262), "solid": true,
	},
	{
		"key": "table_chair_1", "name_fa": "صندلی میز جلسه",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(778, 276), "solid": false,
	},
	{
		"key": "table_chair_2", "name_fa": "صندلی میز جلسه",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(808, 276), "solid": false,
	},
	{
		"key": "table_chair_3", "name_fa": "صندلی میز جلسه",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(858, 276), "solid": false,
	},
	{
		"key": "table_chair_4", "name_fa": "صندلی میز جلسه",
		"texture": "res://assets/sprites/command_center/office_chair.png",
		"pos": Vector2(888, 276), "solid": false,
	},
	{
		"key": "telecomms_relay_3", "name_fa": "رلهٔ مخابراتی",
		"texture": "res://assets/sprites/command_center/telecomms_relay.png",
		"pos": Vector2(992, 228), "solid": true,
	},
	{
		"key": "rack_east_2", "name_fa": "قفسهٔ تجهیزات",
		"texture": "res://assets/sprites/command_center/rack.png",
		"pos": Vector2(992, 272), "solid": true,
	},
	{
		"key": "plant_east_2", "name_fa": "گلدان",
		"texture": "res://assets/sprites/command_center/plant.png",
		"pos": Vector2(995, 262), "solid": false,
	},
	{
		"key": "cable_north_1", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(745, 218), "solid": false,
	},
	{
		"key": "cable_north_2", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(760, 218), "solid": false,
	},
	{
		"key": "cable_north_3", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(775, 218), "solid": false,
	},
	{
		"key": "cable_north_4", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(790, 218), "solid": false,
	},
	{
		"key": "cable_north_5", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(805, 218), "solid": false,
	},
	{
		"key": "cable_north_6", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(820, 218), "solid": false,
	},
	{
		"key": "cable_north_7", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(835, 218), "solid": false,
	},
	{
		"key": "cable_north_8", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(850, 218), "solid": false,
	},
	{
		"key": "cable_north_9", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(865, 218), "solid": false,
	},
	{
		"key": "cable_north_10", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(880, 218), "solid": false,
	},
	{
		"key": "cable_north_11", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(895, 218), "solid": false,
	},
	{
		"key": "cable_north_12", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(910, 218), "solid": false,
	},
	{
		"key": "cable_south_1", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(761, 310), "solid": false,
	},
	{
		"key": "cable_south_2", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(777, 310), "solid": false,
	},
	{
		"key": "cable_south_3", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(793, 310), "solid": false,
	},
	{
		"key": "cable_south_4", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(809, 310), "solid": false,
	},
	{
		"key": "cable_south_5", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(825, 310), "solid": false,
	},
	{
		"key": "cable_south_6", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(841, 310), "solid": false,
	},
	{
		"key": "cable_south_7", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(857, 310), "solid": false,
	},
	{
		"key": "cable_south_8", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(873, 310), "solid": false,
	},
	{
		"key": "cable_south_9", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(889, 310), "solid": false,
	},
	{
		"key": "cable_south_10", "name_fa": "کابل برق",
		"texture": "res://assets/sprites/command_center/cable.png",
		"pos": Vector2(905, 310), "solid": false,
	},
	{
		"key": "sign_security", "name_fa": "تابلوی امنیت",
		"texture": "res://assets/sprites/command_center/sign_security.png",
		"pos": Vector2(738, 182), "solid": false,
	},
	{
		"key": "sign_evac", "name_fa": "تابلوی تخلیه",
		"texture": "res://assets/sprites/command_center/sign_evac.png",
		"pos": Vector2(945, 205), "solid": false,
	},
	{
		"key": "poster_west", "name_fa": "پوستر ایستگاه",
		"texture": "res://assets/sprites/command_center/poster.png",
		"pos": Vector2(725, 262), "solid": false,
	},
	{
		"key": "poster_east", "name_fa": "پوستر ایستگاه",
		"texture": "res://assets/sprites/command_center/poster.png",
		"pos": Vector2(940, 245), "solid": false,
	},
	{
		"key": "extinguisher_west", "name_fa": "کپسول آتش‌نشانی",
		"texture": "res://assets/sprites/command_center/extinguisher.png",
		"pos": Vector2(715, 238), "solid": false,
	},
	{
		"key": "extinguisher_south", "name_fa": "کپسول آتش‌نشانی",
		"texture": "res://assets/sprites/command_center/extinguisher.png",
		"pos": Vector2(860, 312), "solid": false,
	},
	{
		"key": "flag_centre", "name_fa": "پرچم ایستگاه",
		"texture": "res://assets/sprites/command_center/flag_nt.png",
		"pos": Vector2(830, 205), "solid": false,
	},
]

## Floor (2027-01-01): real SPLURT turf sprites tiled over the room
## polygon, adapted from the BoxStation bridge turf census (iron
## dark smooth_large main, plating, carpet red/royalblue accents).
## Sources: assets/splurt/icons/turf/floors.dmi states 'dark_large',
## 'darkfull', 'plating'; floors/carpet.dmi 'carpet-0';
## floors/carpet_blue.dmi 'carpet_blue-0'. Cell 12.8 image px =
## 38.4 world px, matching PROP_SCALE 1.2 on 32px sprites.
const FLOOR_CELL_IMAGE := 12.8
const FLOOR_TEXTURES := {
	"dark": "res://assets/sprites/command_center/floor_dark.png",
	"darkfull": "res://assets/sprites/command_center/floor_darkfull.png",
	"plating": "res://assets/sprites/command_center/floor_plating.png",
	"carpet_red": "res://assets/sprites/command_center/floor_carpet_red.png",
	"carpet_blue": "res://assets/sprites/command_center/floor_carpet_blue.png",
}
## Carpet centrepiece (image px) under transmit console + holotable,
## ringed by blue carpet; border cells (neighbour outside the room
## polygon) get plating, the rest checker dark/darkfull.
const FLOOR_CARPET_RECT := Rect2(800, 212, 125, 48)
