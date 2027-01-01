extends RefCounted
## Last Signal — communications room props (furnished 2027-01-01).
##
## Absolute separation: this data lives in the communications folder
## and is read only by communications.gd. Sprite art is shared
## (assets/), logic is not.
##
## Positions are IMAGE px (1280x720 ship map); the room script
## multiplies by MAP_SCALE (3.0). Every position was verified inside
## the room floor polygon (ship_map_data_communications.gd), clear
## of the spawn (1110, 352) and of the open west entry path (this
## room has no door; the corridor enters from the west).
##
## Sprites extracted from the SPLURT asset library (AGPL-3.0, see
## assets/splurt/README.md) with tools/extract_dmi.py:
##   relay/processor/comm_server/message_server/hub/bus/broadcaster/
##   broadcast_receiver/blackbox/antenna_control/server_rack
##     <- assets/splurt/icons/obj/machines/telecomms.dmi
##        (states: relay, processor, comm_server, message_server,
##         hub, bus, broadcaster, "broadcast receiver", blackbox,
##         AAS_On, comm_server_o)
##   comm_console   <- icons/obj/machines/computer.dmi state "comm"
##   signal_console <- icons/obj/machines/modular_console.dmi "comm"
##   fax            <- icons/obj/machines/fax.dmi state "fax"
##   office_chair/stool <- icons/obj/chairs.dmi
##        (officechair_dark dir 1, stool)
##   headset        <- icons/obj/clothing/headsets.dmi "com_headset"
##
## Entry fields: key, name_fa, texture, pos (image px), solid,
## message ("" = not interactable), scale (sprite scale; the medbay
## precedent is 0.6 for 32px sprites, consoles are drawn larger
## because their art is a shallow desk screen).

const PROP_SCALE := 0.6

const PROPS: Array = [
	# North wall: the telecomms machine row.
	{"key": "relay", "name_fa": "رلهٔ مخابراتی", "texture": "res://assets/sprites/communications/relay.png", "pos": Vector2(1065, 288), "solid": true, "message": "", "scale": PROP_SCALE},
	{"key": "processor", "name_fa": "پردازندهٔ سیگنال", "texture": "res://assets/sprites/communications/processor.png", "pos": Vector2(1095, 288), "solid": true, "message": "", "scale": PROP_SCALE},
	{"key": "comm_server", "name_fa": "سرور مخابرات", "texture": "res://assets/sprites/communications/comm_server.png", "pos": Vector2(1125, 288), "solid": true, "message": "", "scale": PROP_SCALE},
	{"key": "message_server", "name_fa": "سرور پیام‌ها", "texture": "res://assets/sprites/communications/message_server.png", "pos": Vector2(1155, 288), "solid": true, "message": "", "scale": PROP_SCALE},
	# West wall, clear of the entry path centre.
	{"key": "broadcaster", "name_fa": "فرستندهٔ پخش", "texture": "res://assets/sprites/communications/broadcaster.png", "pos": Vector2(1052, 322), "solid": true, "message": "", "scale": PROP_SCALE},
	{"key": "broadcast_receiver", "name_fa": "گیرندهٔ پخش", "texture": "res://assets/sprites/communications/broadcast_receiver.png", "pos": Vector2(1052, 398), "solid": true, "message": "", "scale": PROP_SCALE},
	# East wall of the main body.
	{"key": "hub", "name_fa": "هاب شبکه", "texture": "res://assets/sprites/communications/hub.png", "pos": Vector2(1162, 322), "solid": true, "message": "", "scale": PROP_SCALE},
	{"key": "bus", "name_fa": "گذرگاه داده", "texture": "res://assets/sprites/communications/bus.png", "pos": Vector2(1162, 352), "solid": true, "message": "", "scale": PROP_SCALE},
	# South operator row: two interactable consoles + chairs.
	{"key": "comm_console", "name_fa": "کنسول مخابرات", "texture": "res://assets/sprites/communications/comm_console.png", "pos": Vector2(1082, 408), "solid": true, "message": "کنسول مخابرات: همهٔ کانال‌ها ساکت‌اند. آخرین پیام ثبت‌شده، درست قبل از نور ناهنجاری ارسال شده.", "scale": 1.4},
	{"key": "signal_console", "name_fa": "کنسول قدرت سیگنال", "texture": "res://assets/sprites/communications/signal_console.png", "pos": Vector2(1132, 408), "solid": true, "message": "کنسول قدرت سیگنال: آنتن اصلی آفلاین است. برای ارسال سیگنال اضطراری، اول باید هر ۳ دکل روشن شوند.", "scale": 1.4},
	{"key": "office_chair", "name_fa": "صندلی اپراتور", "texture": "res://assets/sprites/communications/office_chair.png", "pos": Vector2(1082, 428), "solid": false, "message": "", "scale": PROP_SCALE},
	{"key": "office_chair_2", "name_fa": "صندلی اپراتور", "texture": "res://assets/sprites/communications/office_chair.png", "pos": Vector2(1132, 428), "solid": false, "message": "", "scale": PROP_SCALE},
	{"key": "headset", "name_fa": "هدست مخابرات", "texture": "res://assets/sprites/communications/headset.png", "pos": Vector2(1107, 404), "solid": false, "message": "", "scale": PROP_SCALE},
	{"key": "fax", "name_fa": "دستگاه فکس", "texture": "res://assets/sprites/communications/fax.png", "pos": Vector2(1160, 408), "solid": true, "message": "", "scale": PROP_SCALE},
	{"key": "blackbox", "name_fa": "جعبهٔ سیاه", "texture": "res://assets/sprites/communications/blackbox.png", "pos": Vector2(1160, 432), "solid": true, "message": "", "scale": PROP_SCALE},
	{"key": "stool", "name_fa": "چهارپایه", "texture": "res://assets/sprites/communications/stool.png", "pos": Vector2(1055, 432), "solid": false, "message": "", "scale": PROP_SCALE},
	# East alcove: antenna control + spare server rack.
	{"key": "antenna_control", "name_fa": "کنترل آنتن", "texture": "res://assets/sprites/communications/antenna_control.png", "pos": Vector2(1222, 342), "solid": true, "message": "کنترل آنتن: آنتن به سمت زمین قفل شده، ولی بدون برق دکل‌ها چیزی ارسال نمی‌شود.", "scale": PROP_SCALE},
	{"key": "server_rack", "name_fa": "رک سرور یدکی", "texture": "res://assets/sprites/communications/server_rack.png", "pos": Vector2(1222, 378), "solid": true, "message": "", "scale": PROP_SCALE},
	{"key": "stool_2", "name_fa": "چهارپایه", "texture": "res://assets/sprites/communications/stool.png", "pos": Vector2(1208, 360), "solid": false, "message": "", "scale": PROP_SCALE},
]
