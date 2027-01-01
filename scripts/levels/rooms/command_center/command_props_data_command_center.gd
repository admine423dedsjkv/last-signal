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
## the room script multiplies by MAP_SCALE (3.0). Sprite scale 0.6,
## same as the medbay clinic props. Every position was verified
## inside the room floor polygon, clear of the spawn (830, 242) and
## of both doorways (704, 248) and (835, 322).
##
## Entry fields: key, name_fa, texture, pos (image px), solid, and
## optionally interact_label + message (interactable console), or
## is_transmit_console for the emergency transmitter. The transmit
## console sits at the canonical (820, 230) image px = world
## (2460, 690), where the original level_01 put it.

const PROP_SCALE := 0.6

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
]
