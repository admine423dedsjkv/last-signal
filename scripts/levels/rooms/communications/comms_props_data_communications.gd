extends RefCounted
## Last Signal — communications room props (furnished 2027-01-01,
## densified same day from the BoxStation tcommsat crop).
##
## Adapted from SPLURT BoxStation.dmm /area/station/tcommsat/
## server+computer (x97-109, y85-93): telecomms machine banks,
## server racks, work tables with subspace parts, cable runs,
## trimline decals, signs and lights, re-laid to fit this room.
## Absolute separation: this data lives in the communications
## folder and is read only by communications.gd.
##
## Positions are IMAGE px (1280x720 ship map); the room script
## multiplies by MAP_SCALE (3.0). Every position verified inside
## the room floor polygon, clear of spawn (1110, 352) and of the
## open west entry path (no door; corridor enters from the west).
##
## Sprites extracted from the SPLURT library (AGPL-3.0, see
## assets/splurt/README.md) with tools/extract_dmi.py:
##   relay/processor/comm_server/message_server/hub/bus/
##   broadcaster/broadcast_receiver/blackbox/antenna_control/
##   server_rack <- icons/obj/machines/telecomms.dmi
##   comm_console <- icons/obj/machines/computer.dmi "comm"
##   signal_console <- icons/obj/machines/modular_console.dmi "comm"
##   fax <- icons/obj/machines/fax.dmi; office_chair/stool <-
##   icons/obj/chairs.dmi; headset <- icons/obj/clothing/headsets.dmi
##   table <- icons/obj/smooth_structures/table.dmi "table-255"
##   cable_h/cable_v <- icons/obj/pipes_n_cables/layer_cable.dmi
##   subspace_* / ansible_crystal <- icons/obj/devices/stock_parts.dmi
##   sign_telecomms <- icons/obj/signs.dmi "telecomms"
##   light_tube <- icons/obj/lighting.dmi "tube"
##   crate <- icons/obj/storage/crates.dmi; trimline <-
##   icons/turf/decals.dmi "warningline"
## Floor tiles (in communications.gd): icons/turf/floors.dmi
##   dark_large / dark / gcircuit / rcircuit / plating.
##
## Entry fields: key, name_fa, texture, pos (image px), solid,
## message ("" = not interactable), scale (1.2; consoles 1.8).

const PROP_SCALE := 1.2

const PROPS: Array = [
	{"key": "relay_n0", "name_fa": "رلهٔ مخابراتی", "texture": "res://assets/sprites/communications/relay.png", "pos": Vector2(1058, 284), "solid": true, "message": "", "scale": 1.2},
	{"key": "processor_n1", "name_fa": "پردازندهٔ سیگنال", "texture": "res://assets/sprites/communications/processor.png", "pos": Vector2(1074, 284), "solid": true, "message": "", "scale": 1.2},
	{"key": "comm_server_n2", "name_fa": "سرور مخابرات", "texture": "res://assets/sprites/communications/comm_server.png", "pos": Vector2(1090, 284), "solid": true, "message": "", "scale": 1.2},
	{"key": "message_server_n3", "name_fa": "سرور پیام‌ها", "texture": "res://assets/sprites/communications/message_server.png", "pos": Vector2(1106, 284), "solid": true, "message": "", "scale": 1.2},
	{"key": "hub_n4", "name_fa": "هاب شبکه", "texture": "res://assets/sprites/communications/hub.png", "pos": Vector2(1122, 284), "solid": true, "message": "", "scale": 1.2},
	{"key": "bus_n5", "name_fa": "گذرگاه داده", "texture": "res://assets/sprites/communications/bus.png", "pos": Vector2(1138, 284), "solid": true, "message": "", "scale": 1.2},
	{"key": "relay_n6", "name_fa": "رلهٔ مخابراتی", "texture": "res://assets/sprites/communications/relay.png", "pos": Vector2(1154, 284), "solid": true, "message": "", "scale": 1.2},
	{"key": "processor_n7", "name_fa": "پردازندهٔ سیگنال", "texture": "res://assets/sprites/communications/processor.png", "pos": Vector2(1170, 284), "solid": true, "message": "", "scale": 1.2},
	{"key": "server_rack_n0", "name_fa": "رک سرور", "texture": "res://assets/sprites/communications/server_rack.png", "pos": Vector2(1066, 302), "solid": true, "message": "", "scale": 1.2},
	{"key": "server_rack_n1", "name_fa": "رک سرور", "texture": "res://assets/sprites/communications/server_rack.png", "pos": Vector2(1082, 302), "solid": true, "message": "", "scale": 1.2},
	{"key": "server_rack_n2", "name_fa": "رک سرور", "texture": "res://assets/sprites/communications/server_rack.png", "pos": Vector2(1098, 302), "solid": true, "message": "", "scale": 1.2},
	{"key": "server_rack_n3", "name_fa": "رک سرور", "texture": "res://assets/sprites/communications/server_rack.png", "pos": Vector2(1114, 302), "solid": true, "message": "", "scale": 1.2},
	{"key": "server_rack_n4", "name_fa": "رک سرور", "texture": "res://assets/sprites/communications/server_rack.png", "pos": Vector2(1130, 302), "solid": true, "message": "", "scale": 1.2},
	{"key": "server_rack_n5", "name_fa": "رک سرور", "texture": "res://assets/sprites/communications/server_rack.png", "pos": Vector2(1146, 302), "solid": true, "message": "", "scale": 1.2},
	{"key": "server_rack_n6", "name_fa": "رک سرور", "texture": "res://assets/sprites/communications/server_rack.png", "pos": Vector2(1162, 302), "solid": true, "message": "", "scale": 1.2},
	{"key": "broadcaster", "name_fa": "فرستندهٔ پخش", "texture": "res://assets/sprites/communications/broadcaster.png", "pos": Vector2(1048, 306), "solid": true, "message": "", "scale": 1.2},
	{"key": "broadcaster_2", "name_fa": "فرستندهٔ پخش", "texture": "res://assets/sprites/communications/broadcaster.png", "pos": Vector2(1048, 322), "solid": true, "message": "", "scale": 1.2},
	{"key": "broadcast_receiver", "name_fa": "گیرندهٔ پخش", "texture": "res://assets/sprites/communications/broadcast_receiver.png", "pos": Vector2(1048, 396), "solid": true, "message": "", "scale": 1.2},
	{"key": "broadcast_receiver_2", "name_fa": "گیرندهٔ پخش", "texture": "res://assets/sprites/communications/broadcast_receiver.png", "pos": Vector2(1048, 412), "solid": true, "message": "", "scale": 1.2},
	{"key": "comm_server_e0", "name_fa": "سرور مخابرات", "texture": "res://assets/sprites/communications/comm_server.png", "pos": Vector2(1178, 306), "solid": true, "message": "", "scale": 1.2},
	{"key": "message_server_e1", "name_fa": "سرور پیام‌ها", "texture": "res://assets/sprites/communications/message_server.png", "pos": Vector2(1178, 322), "solid": true, "message": "", "scale": 1.2},
	{"key": "hub_e2", "name_fa": "هاب شبکه", "texture": "res://assets/sprites/communications/hub.png", "pos": Vector2(1178, 338), "solid": true, "message": "", "scale": 1.2},
	{"key": "bus_e3", "name_fa": "گذرگاه داده", "texture": "res://assets/sprites/communications/bus.png", "pos": Vector2(1178, 354), "solid": true, "message": "", "scale": 1.2},
	{"key": "antenna_control", "name_fa": "کنترل آنتن", "texture": "res://assets/sprites/communications/antenna_control.png", "pos": Vector2(1228, 330), "solid": true, "message": "کنترل آنتن: آنتن به سمت زمین قفل شده، ولی بدون برق دکل‌ها چیزی ارسال نمی‌شود.", "scale": 1.2},
	{"key": "server_rack_a", "name_fa": "رک سرور یدکی", "texture": "res://assets/sprites/communications/server_rack.png", "pos": Vector2(1228, 348), "solid": true, "message": "", "scale": 1.2},
	{"key": "relay_a", "name_fa": "رلهٔ مخابراتی", "texture": "res://assets/sprites/communications/relay.png", "pos": Vector2(1228, 366), "solid": true, "message": "", "scale": 1.2},
	{"key": "hub_a", "name_fa": "هاب شبکه", "texture": "res://assets/sprites/communications/hub.png", "pos": Vector2(1210, 330), "solid": true, "message": "", "scale": 1.2},
	{"key": "processor_a", "name_fa": "پردازندهٔ سیگنال", "texture": "res://assets/sprites/communications/processor.png", "pos": Vector2(1210, 366), "solid": true, "message": "", "scale": 1.2},
	{"key": "stool_a", "name_fa": "چهارپایه", "texture": "res://assets/sprites/communications/stool.png", "pos": Vector2(1214, 348), "solid": false, "message": "", "scale": 1.2},
	{"key": "comm_console", "name_fa": "کنسول مخابرات", "texture": "res://assets/sprites/communications/comm_console.png", "pos": Vector2(1074, 410), "solid": true, "message": "کنسول مخابرات: همهٔ کانال‌ها ساکت‌اند. آخرین پیام ثبت‌شده، درست قبل از نور ناهنجاری ارسال شده.", "scale": 1.8},
	{"key": "signal_console", "name_fa": "کنسول قدرت سیگنال", "texture": "res://assets/sprites/communications/signal_console.png", "pos": Vector2(1106, 410), "solid": true, "message": "کنسول قدرت سیگنال: آنتن اصلی آفلاین است. برای ارسال سیگنال اضطراری، اول باید هر ۳ دکل روشن شوند.", "scale": 1.8},
	{"key": "fax", "name_fa": "دستگاه فکس", "texture": "res://assets/sprites/communications/fax.png", "pos": Vector2(1138, 410), "solid": true, "message": "", "scale": 1.2},
	{"key": "blackbox", "name_fa": "جعبهٔ سیاه", "texture": "res://assets/sprites/communications/blackbox.png", "pos": Vector2(1154, 410), "solid": true, "message": "", "scale": 1.2},
	{"key": "blackbox_2", "name_fa": "جعبهٔ سیاه", "texture": "res://assets/sprites/communications/blackbox.png", "pos": Vector2(1154, 428), "solid": true, "message": "", "scale": 1.2},
	{"key": "office_chair_0", "name_fa": "صندلی اپراتور", "texture": "res://assets/sprites/communications/office_chair.png", "pos": Vector2(1074, 428), "solid": false, "message": "", "scale": 1.2},
	{"key": "office_chair_1", "name_fa": "صندلی اپراتور", "texture": "res://assets/sprites/communications/office_chair.png", "pos": Vector2(1106, 428), "solid": false, "message": "", "scale": 1.2},
	{"key": "office_chair_2", "name_fa": "صندلی اپراتور", "texture": "res://assets/sprites/communications/office_chair.png", "pos": Vector2(1138, 428), "solid": false, "message": "", "scale": 1.2},
	{"key": "headset", "name_fa": "هدست مخابرات", "texture": "res://assets/sprites/communications/headset.png", "pos": Vector2(1090, 406), "solid": false, "message": "", "scale": 1.2},
	{"key": "headset_2", "name_fa": "هدست مخابرات", "texture": "res://assets/sprites/communications/headset.png", "pos": Vector2(1122, 406), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_0", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1062, 446), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_amplifier_0", "name_fa": "تقویت‌کنندهٔ زیرفضایی", "texture": "res://assets/sprites/communications/subspace_amplifier.png", "pos": Vector2(1062, 442), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_1", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1078, 446), "solid": true, "message": "", "scale": 1.2},
	{"key": "ansible_crystal_1", "name_fa": "کریستال آنسیبل", "texture": "res://assets/sprites/communications/ansible_crystal.png", "pos": Vector2(1078, 442), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_2", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1094, 446), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_transmitter_2", "name_fa": "فرستندهٔ زیرفضایی", "texture": "res://assets/sprites/communications/subspace_transmitter.png", "pos": Vector2(1094, 442), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_3", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1110, 446), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_ansible_3", "name_fa": "آنسیبل زیرفضایی", "texture": "res://assets/sprites/communications/subspace_ansible.png", "pos": Vector2(1110, 442), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_4", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1126, 446), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_amplifier_4", "name_fa": "تقویت‌کنندهٔ زیرفضایی", "texture": "res://assets/sprites/communications/subspace_amplifier.png", "pos": Vector2(1126, 442), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_5", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1142, 446), "solid": true, "message": "", "scale": 1.2},
	{"key": "ansible_crystal_5", "name_fa": "کریستال آنسیبل", "texture": "res://assets/sprites/communications/ansible_crystal.png", "pos": Vector2(1142, 442), "solid": false, "message": "", "scale": 1.2},
	{"key": "crate_0", "name_fa": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/communications/crate.png", "pos": Vector2(1048, 446), "solid": true, "message": "", "scale": 1.2},
	{"key": "crate_1", "name_fa": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/communications/crate.png", "pos": Vector2(1096, 458), "solid": true, "message": "", "scale": 1.2},
	{"key": "crate_2", "name_fa": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/communications/crate.png", "pos": Vector2(1154, 446), "solid": true, "message": "", "scale": 1.2},
	{"key": "crate_3", "name_fa": "جعبهٔ تجهیزات", "texture": "res://assets/sprites/communications/crate.png", "pos": Vector2(1170, 428), "solid": true, "message": "", "scale": 1.2},
	{"key": "cable_n0", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1058, 293), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_n1", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1071, 293), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_n2", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1084, 293), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_n3", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1097, 293), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_n4", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1110, 293), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_n5", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1123, 293), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_n6", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1136, 293), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_n7", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1149, 293), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_n8", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1162, 293), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_e0", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_v.png", "pos": Vector2(1180, 306), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_e1", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_v.png", "pos": Vector2(1180, 319), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_e2", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_v.png", "pos": Vector2(1180, 332), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_e3", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_v.png", "pos": Vector2(1180, 345), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_e4", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_v.png", "pos": Vector2(1180, 358), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_s0", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1074, 420), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_s1", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1087, 420), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_s2", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1100, 420), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_s3", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1113, 420), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_s4", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1126, 420), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_s5", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1139, 420), "solid": false, "message": "", "scale": 1.2},
	{"key": "trimline_0", "name_fa": "خط هشدار", "texture": "res://assets/sprites/communications/trimline.png", "pos": Vector2(1062, 398), "solid": false, "message": "", "scale": 1.2},
	{"key": "trimline_1", "name_fa": "خط هشدار", "texture": "res://assets/sprites/communications/trimline.png", "pos": Vector2(1075, 398), "solid": false, "message": "", "scale": 1.2},
	{"key": "trimline_2", "name_fa": "خط هشدار", "texture": "res://assets/sprites/communications/trimline.png", "pos": Vector2(1088, 398), "solid": false, "message": "", "scale": 1.2},
	{"key": "trimline_3", "name_fa": "خط هشدار", "texture": "res://assets/sprites/communications/trimline.png", "pos": Vector2(1101, 398), "solid": false, "message": "", "scale": 1.2},
	{"key": "trimline_4", "name_fa": "خط هشدار", "texture": "res://assets/sprites/communications/trimline.png", "pos": Vector2(1114, 398), "solid": false, "message": "", "scale": 1.2},
	{"key": "trimline_5", "name_fa": "خط هشدار", "texture": "res://assets/sprites/communications/trimline.png", "pos": Vector2(1127, 398), "solid": false, "message": "", "scale": 1.2},
	{"key": "trimline_6", "name_fa": "خط هشدار", "texture": "res://assets/sprites/communications/trimline.png", "pos": Vector2(1140, 398), "solid": false, "message": "", "scale": 1.2},
	{"key": "sign_0", "name_fa": "تابلوی مخابرات", "texture": "res://assets/sprites/communications/sign_telecomms.png", "pos": Vector2(1080, 272), "solid": false, "message": "", "scale": 1.2},
	{"key": "sign_1", "name_fa": "تابلوی مخابرات", "texture": "res://assets/sprites/communications/sign_telecomms.png", "pos": Vector2(1112, 272), "solid": false, "message": "", "scale": 1.2},
	{"key": "sign_2", "name_fa": "تابلوی مخابرات", "texture": "res://assets/sprites/communications/sign_telecomms.png", "pos": Vector2(1144, 272), "solid": false, "message": "", "scale": 1.2},
	{"key": "light_0", "name_fa": "چراغ سقفی", "texture": "res://assets/sprites/communications/light_tube.png", "pos": Vector2(1064, 268), "solid": false, "message": "", "scale": 1.2},
	{"key": "light_1", "name_fa": "چراغ سقفی", "texture": "res://assets/sprites/communications/light_tube.png", "pos": Vector2(1096, 268), "solid": false, "message": "", "scale": 1.2},
	{"key": "light_2", "name_fa": "چراغ سقفی", "texture": "res://assets/sprites/communications/light_tube.png", "pos": Vector2(1128, 268), "solid": false, "message": "", "scale": 1.2},
	{"key": "light_3", "name_fa": "چراغ سقفی", "texture": "res://assets/sprites/communications/light_tube.png", "pos": Vector2(1160, 268), "solid": false, "message": "", "scale": 1.2},
	{"key": "stool_1", "name_fa": "چهارپایه", "texture": "res://assets/sprites/communications/stool.png", "pos": Vector2(1058, 428), "solid": false, "message": "", "scale": 1.2},
	{"key": "stool_2", "name_fa": "چهارپایه", "texture": "res://assets/sprites/communications/stool.png", "pos": Vector2(1162, 430), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_c0", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1078, 332), "solid": true, "message": "", "scale": 1.2},
	{"key": "ansible_crystal_c0", "name_fa": "کریستال آنسیبل", "texture": "res://assets/sprites/communications/ansible_crystal.png", "pos": Vector2(1078, 328), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_d0", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1078, 374), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_ansible_d0", "name_fa": "آنسیبل زیرفضایی", "texture": "res://assets/sprites/communications/subspace_ansible.png", "pos": Vector2(1078, 370), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_c1", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1094, 332), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_transmitter_c1", "name_fa": "فرستندهٔ زیرفضایی", "texture": "res://assets/sprites/communications/subspace_transmitter.png", "pos": Vector2(1094, 328), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_d1", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1094, 374), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_amplifier_d1", "name_fa": "تقویت‌کنندهٔ زیرفضایی", "texture": "res://assets/sprites/communications/subspace_amplifier.png", "pos": Vector2(1094, 370), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_c2", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1110, 332), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_ansible_c2", "name_fa": "آنسیبل زیرفضایی", "texture": "res://assets/sprites/communications/subspace_ansible.png", "pos": Vector2(1110, 328), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_d2", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1110, 374), "solid": true, "message": "", "scale": 1.2},
	{"key": "ansible_crystal_d2", "name_fa": "کریستال آنسیبل", "texture": "res://assets/sprites/communications/ansible_crystal.png", "pos": Vector2(1110, 370), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_c3", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1126, 332), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_amplifier_c3", "name_fa": "تقویت‌کنندهٔ زیرفضایی", "texture": "res://assets/sprites/communications/subspace_amplifier.png", "pos": Vector2(1126, 328), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_d3", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1126, 374), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_transmitter_d3", "name_fa": "فرستندهٔ زیرفضایی", "texture": "res://assets/sprites/communications/subspace_transmitter.png", "pos": Vector2(1126, 370), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_c4", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1142, 332), "solid": true, "message": "", "scale": 1.2},
	{"key": "ansible_crystal_c4", "name_fa": "کریستال آنسیبل", "texture": "res://assets/sprites/communications/ansible_crystal.png", "pos": Vector2(1142, 328), "solid": false, "message": "", "scale": 1.2},
	{"key": "table_d4", "name_fa": "میز کار", "texture": "res://assets/sprites/communications/table.png", "pos": Vector2(1142, 374), "solid": true, "message": "", "scale": 1.2},
	{"key": "subspace_ansible_d4", "name_fa": "آنسیبل زیرفضایی", "texture": "res://assets/sprites/communications/subspace_ansible.png", "pos": Vector2(1142, 370), "solid": false, "message": "", "scale": 1.2},
	{"key": "relay_c0", "name_fa": "رلهٔ مخابراتی", "texture": "res://assets/sprites/communications/relay.png", "pos": Vector2(1062, 332), "solid": true, "message": "", "scale": 1.2},
	{"key": "hub_c0", "name_fa": "هاب شبکه", "texture": "res://assets/sprites/communications/hub.png", "pos": Vector2(1062, 374), "solid": true, "message": "", "scale": 1.2},
	{"key": "relay_c1", "name_fa": "رلهٔ مخابراتی", "texture": "res://assets/sprites/communications/relay.png", "pos": Vector2(1158, 332), "solid": true, "message": "", "scale": 1.2},
	{"key": "hub_c1", "name_fa": "هاب شبکه", "texture": "res://assets/sprites/communications/hub.png", "pos": Vector2(1158, 374), "solid": true, "message": "", "scale": 1.2},
	{"key": "cable_c0", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1082, 353), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_c1", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1095, 353), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_c2", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1108, 353), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_c3", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1121, 353), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_c4", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1134, 353), "solid": false, "message": "", "scale": 1.2},
	{"key": "cable_c5", "name_fa": "کابل داده", "texture": "res://assets/sprites/communications/cable_h.png", "pos": Vector2(1147, 353), "solid": false, "message": "", "scale": 1.2},
]
