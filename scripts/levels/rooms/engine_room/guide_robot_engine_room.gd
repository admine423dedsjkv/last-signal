extends CharacterBody2D
## Last Signal — Guide robot NPC, engine_room (نیروگاه) room-local copy
## (2027-01-01, director instruction Telegram 1531). Absolute
## separation: no references to other rooms or their puzzle specs.
##
## The guide robot is found POWERED DOWN in the engine room — the
## second room after medical. Its three parts (battery, processor,
## servo) are scattered among the engineering props; the room's own
## guide_parts_puzzle_engine_room copy tracks the finds and feeds
## parts_found here. Interacting with the body before all parts are
## found only reports what is missing; with all three it assembles
## and activates, then follows the player at a polite distance and
## answers questions. Before activation it never follows or talks.
## It uses the standard interactable interface (group
## "interactable", interact_label, interact(), set_highlighted(bool)):
## walk up to it, press E, and a space-themed dialogue box opens at the
## bottom of the screen. E / Space / Enter / click advances the lines
## (first press completes the typewriter, next press moves on); the
## player is frozen while talking. First talk gives the full briefing;
## later talks give a short reminder.

signal dialogue_finished
signal guide_activated

## Puzzle knowledge is read live from the game's own puzzle spec
## files — the same constants the panels and mission controllers
## use. Change a dose, a pressure or the light order there and the
## robot's answers change automatically; nothing is hard-coded here.
const MEDBAY_PUZZLES: Script = null # standalone room: medbay spec lives in the medical room
const LAB_PUZZLES: Script = null # standalone room: lab spec lives in the laboratory room

const ROBOT_TEXTURE: Texture2D = preload(
	"res://assets/sprites/atlas-candidates/props/6044_robot_companion.png")
const FONT_REGULAR: Font = preload("res://assets/fonts/Vazirmatn-Regular.ttf")
const FONT_BOLD: Font = preload("res://assets/fonts/Vazirmatn-Bold.ttf")

const ROBOT_NAME := "ربات راهنما"
const TYPE_SPEED := 55.0 # characters per second

const ACTIVATION_LINES: Array[String] = [
	"سلام... سلام! من ربات راهنمای سفینه‌ام. ممنون که قطعاتم رو پیدا کردی و دوباره راهم انداختی؛ از وقتی اون نور اومد، اینجا توی نیروگاه خاموش افتاده بودم.",
	"من از هوش مصنوعی مرکزی جدام و طرف توام، ولی راستش رو بخوای از حادثه چیز زیادی نمی‌دونم؛ حافظه‌م هم مثل بقیه‌ی سیستم‌ها نصفه‌نیمه برگشته.",
	"اینجا نیروگاهه و مأموریتت برق اضطراریه: شبکه آسیب دیده و باید برق رو برگردونی. حواست باشه، با برگشت برق بخش‌های بیشتری باز می‌شن ولی هوش مصنوعی هم کنترل بیشتری می‌گیره.",
	"با WASD یا جهت‌نماها حرکت کن، با E تعامل کن، Q پالس راداره، M نقشه و B تابلوی سرنوشت. از حالا دنبالت میام؛ هر وقت سؤالی داشتی با E باهام حرف بزن.",
]

const FIRST_LINES: Array[String] = [
	"سلام! من ربات راهنمای سفینه‌ام و از وقتی فعالم کردی دنبالت میام. اینجا نیروگاهه؛ قدم بعدی برگردوندن برق اضطراریه.",
	"با کلیدهای WASD یا جهت‌نماها حرکت کن. هر وقت به چیزی نزدیک شدی و پیام تعامل دیدی، با E باهاش کار کن؛ مثل همین گفت‌وگو با من.",
	"مسیر کلی اینه: اول دارو و شیرهای فشار توی بخش پزشکی، بعد برق اضطراری اینجا توی نیروگاه، بعد کارت دسترسی آزمایشگاه، بعد خاموش‌کردن هوش مصنوعی در محفظه‌ی هسته و آخر سر ارسال سیگنال از کنترل مرکزی.",
	"کلید Q پالس راداره، M نقشه رو نشون می‌ده و B تابلوی سرنوشته. هر وقت گم شدی یا یادت رفت قدم بعدی چیه، با E ازم بپرس. موفق باشی!",
]

const REPEAT_LINES: Array[String] = [
	"باز هم سلام! خلاصه‌ی مسیر اینه: دارو و شیرهای فشار در پزشکی، برق اضطراری اینجا در نیروگاه، کارت در آزمایشگاه، هسته و آخرش ارسال سیگنال.",
	"یادت باشه: E برای تعامل، Q برای پالس رادار، M برای نقشه و B برای تابلوی سرنوشت. من دنبالت میام؛ هر وقت خواستی دوباره بپرس.",
]

const GREETING_FIRST := "سلام! من ربات راهنمای سفینه‌ام. ممنون که توی نیروگاه فعالم کردی؛ از حالا دنبالت میام و به سؤال‌هات جواب می‌دم."
const GREETING_REPEAT := "باز هم سلام! بپرس، جواب می‌دم."

## Player questions the robot answers. Choosing one plays its answer
## lines, then returns to the question list (except the goodbye).
const CHOICES := [
	{
		"label": "قدم بعدی من چیه؟",
		"lines": [
			"الان توی نیروگاهی و مأموریتت برق اضطراریه: شبکه رو برگردون تا بخش‌های بیشتری از ORION باز بشن. فقط یادت باشه با برگشت برق، هوش مصنوعی هم کنترل بیشتری می‌گیره.",
			"اگه وسط راه گم شدی، کلید M نقشه رو نشون می‌ده و B تابلوی سرنوشته؛ اونجا قدم فعلی‌ت نوشته شده.",
		],
	},
	{
		"label": "کنترل‌های بازی چیه؟",
		"lines": [
			"با WASD یا جهت‌نماها حرکت کن و با E با آدم‌ها و دستگاه‌ها تعامل کن. Q پالس راداره، M نقشه رو باز می‌کنه و B تابلوی سرنوشته.",
		],
	},
	{
		"label": "برق اضطراری چطور برمی‌گرده؟",
		"lines": [
			"کنسول مدیریت برق و ژنراتورهای ترموالکتریک همین‌جا توی نیروگاهن. اول وضعیت شبکه رو روی کنسول بخون؛ سرنخ هر قدم همون نزدیکی نوشته شده.",
			"بلور سوپرمتر رو دست نزن؛ ناپایداره. از حلقه‌ی خطر زردش رد نشو مگر لازم باشه.",
		],
	},
	{
		"label": "بعد از نیروگاه کجا برم؟",
		"lines": [
			"بعد از برگشت برق، نوبت آزمایشگاهه: اونجا کارت دسترسی محفظه‌ی هسته رو پیدا می‌کنی و اولین سرنخ‌ها درباره‌ی ناهنجاری و خدمه رو می‌بینی.",
			"بعدش هسته و خاموش‌کردن هوش مصنوعی، و آخر سر کنترل مرکزی و ارسال سیگنال نجات به زمین.",
		],
	},
	{
		"label": "راهنمای کامل رو بگو",
		"lines": [],
	},
	{
		"label": "خودم سؤال می‌پرسم ✎",
		"lines": [],
	},
	{
		"label": "خداحافظ",
		"lines": [
			"خداحافظ! من دنبالت میام؛ هر وقت سؤالی داشتی با E صدام کن.",
		],
	},
]

## Offline rule-based answer engine (user choice 2026-12-11): the
## player types a free question, keywords are matched against these
## rules (highest score wins) and the robot answers in Persian.
## No network, no API key, works fully offline.
const RULES := [
	{"keys": ["برق", "ژنراتور", "نیروگاه", "تاسیسات", "تأسیسات"],
		"answer": "اینجا نیروگاهه و مأموریتت برگردوندن برق اضطراریه. کنسول مدیریت برق و ژنراتورهای ترموالکتریک همین‌جان؛ وضعیت شبکه رو روی کنسول بخون. با برگشت برق بخش‌های بیشتری باز می‌شن، ولی هوش مصنوعی هم کنترل بیشتری می‌گیره."},
	{"keys": ["سوپرمتر", "بلور", "تشعشع"],
		"answer": "بلور سوپرمتر ناپایداره و حلقه‌ی خطر زرد دورشه؛ دستش نزن و بی‌جهت نزدیکش نشو."},
	{"keys": ["قطعه", "باتری ربات", "پردازنده", "سروو", "فعالت کردم"],
		"answer": "تو قطعاتم رو پیدا کردی: باتری کنار شارژرهای جنوب، پردازنده نزدیک کنسول توربین و سرووی حرکتی کنار جعبه‌ابزار غرب. ممنون که دوباره راهم انداختی!"},
	{"keys": ["دارو", "نسخه", "شیر", "فشار"],
		"answer": "اون مأموریت بخش پزشکی بود: دارو با دوز درست و شیرهای فشار از کم به زیاد. الان نوبت برق اضطراری اینجاست."},
	{"keys": ["آزمایشگاه", "کارت", "دسترسی"],
		"answer": "بعد از نیروگاه نوبت آزمایشگاهه؛ کارت دسترسی محفظه‌ی هسته اونجاست و اولین سرنخ‌ها درباره‌ی ناهنجاری و خدمه رو هم اونجا می‌بینی."},
	{"keys": ["هسته", "هوش مصنوعی مرکزی", "خاموشش کنم"],
		"answer": "محفظه‌ی هسته با کارت آزمایشگاه باز می‌شه. هوش مصنوعی مرکزی اونجاست و سعی می‌کنه جلوی ارسال سیگنال رو بگیره؛ من از اون جدام و طرف توام."},
	{"keys": ["سیگنال", "کنترل مرکزی", "زمین", "نجات"],
		"answer": "آخر مسیر کنترل مرکزیه: از اونجا سیگنال نجات به زمین فرستاده می‌شه. ولی اول برق، کارت و هسته."},
	{"keys": ["کنترل", "کلید", "حرکت", "wasd", "راه رفتن"],
		"answer": "حرکت با WASD یا جهت‌نماها، تعامل با E، پالس رادار با Q، نقشه با M و تابلوی سرنوشت با B. منوی توقف هم Esc هست."},
	{"keys": ["رادار", "پالس", "پنهان"],
		"answer": "با Q پالس رادار بفرست؛ اشیای پنهان رو آشکار می‌کنه و جای دشمن‌ها رو روی نقشه نشون می‌ده، ولی باتری مصرف می‌کنه."},
	{"keys": ["نقشه", "مینی مپ", "مینی‌مپ", "گم شدم", "کجام"],
		"answer": "با M نقشه رو باز کن؛ جای خودت و بخش‌های سفینه روش معلومه. قدم فعلی‌ت هم توی تابلوی سرنوشت با کلید B نوشته شده."},
	{"keys": ["سرنوشت", "هدف", "قدم بعدی", "چیکار کنم", "چه کار کنم", "ماموریت", "مأموریت"],
		"answer": "مسیرت اینه: دارو و شیرهای فشار در پزشکی، برق اضطراری اینجا در نیروگاه، کارت در آزمایشگاه، هسته و آخرش ارسال سیگنال. قدم فعلی‌ت توی تابلوی سرنوشت (B) هست."},
	{"keys": ["دشمن", "نگهبان", "ربات امنیتی", "کاوشگر", "دنبالم"],
		"answer": "ربات کاوشگر دست هوش مصنوعی مرکزیه و دنبالت می‌کنه تا جلوی سیگنال رو بگیره. با پالس رادار (Q) جاش رو روی نقشه ببین و از دیدش دور بمون."},
	{"keys": ["باتری", "سلول انرژی", "شارژ"],
		"answer": "پالس رادار باتری مصرف می‌کنه. سلول انرژی و باتری توی سفینه پیدا می‌شه؛ برشون دار تا شارژت برگرده."},
	{"keys": ["بخش", "اتاق", "کجا", "سفینه"],
		"answer": "بخش‌های سفینه: راهروی مرکزی، بخش پزشکی، نیروگاه، آزمایشگاه، کابین خلبان، مخابرات و کنترل مرکزی. نقشه با M همه رو نشون می‌ده."},
	{"keys": ["داستان", "orion", "اوریون", "حادثه", "ناهنجاری", "خدمه"],
		"answer": "سفینه‌ی ORION داشت یه ناهنجاری فضایی رو بررسی می‌کرد که یه برق نور همه‌چیز رو به هم ریخت؛ خدمه ناپدید شدن و تو با فراموشی بیدار شدی. راستش بیشتر از این نمی‌دونم؛ حافظه‌م نصفه‌ست."},
	{"keys": ["گیر کردم", "کمک", "نمی دونم", "نمی‌دونم"],
		"answer": "اول تابلوی سرنوشت (B) رو ببین، بعد نقشه (M). یادداشت‌ها و کنسول‌های نزدیک هر مأموریت رو با E بخون؛ سرنخ همون نزدیکیه."},
	{"keys": ["تو کی هستی", "اسمت", "ربات راهنما"],
		"answer": "من ربات راهنمای سفینه‌ام؛ توی نیروگاه خاموش افتاده بودم و تو با پیدا کردن قطعاتم فعالم کردی. از حالا دنبالت میام."},
	{"keys": ["سلام", "درود"],
		"answer": "سلام! بپرس، جواب می‌دم. درباره‌ی برق اضطراری، نیروگاه، قدم بعدی یا کنترل‌ها هر چی خواستی بپرس."},
	{"keys": ["ممنون", "مرسی", "تشکر"],
		"answer": "خواهش می‌کنم! این منم که باید ممنون باشم؛ قطعاتم رو پیدا کردی و راهم انداختی."},
	{"keys": ["خداحافظ", "بای"],
		"answer": "خداحافظ! من دنبالت میام؛ هر وقت خواستی با E صدام کن."},
]

const FALLBACK_ANSWER := "این رو نمی‌دونم. درباره‌ی برق اضطراری و نیروگاه، قدم بعدی، کنترل‌ها یا مسیر مأموریت‌ها ازم بپرس؛ یا از فهرست سؤال‌ها انتخاب کن."

@export var interact_label: String = "بررسی ربات راهنمای خاموش"

## Activation state (parts puzzle): the body starts powered down.
## The room's guide_parts_puzzle copy calls set_parts_found() as the
## player collects the battery, processor and servo.
var activated := false
var parts_found := 0
var parts_needed := 3

var _talked_before := false
var _open := false
var _choosing := false
var _asking := false
var _after_lines := "choices" # "choices" or "close"
var _lines: Array[String] = []
var _line_index := 0
var _chars_shown := 0.0
var _opened_msec := 0
var _bob_time := 0.0
## 8-way travel sector + diagonal lean (director rule 2026-01-01:
## every character moves in 8 directions; single hover texture, so
## diagonals read via flip + lean toward the travel direction).
var move_sector: String = "down"
var _lean := 0.0
var _highlighted := false

@onready var sprite: Sprite2D = $Sprite2D
@onready var bang_label: Label = $BangLabel

var _layer: CanvasLayer
var _panel: PanelContainer
var _name_label: Label
var _text_label: Label
var _hint_label: Label
var _choices_box: VBoxContainer
var _input_row: HBoxContainer
var _line_edit: LineEdit


## Follow behaviour: hover after the player, keeping a polite gap.
## Starts moving beyond FOLLOW_START, settles inside FOLLOW_STOP
## (hysteresis, so it never jitters), speed grows with distance.
## If the player gets very far (doors, teleports), it quietly
## reappears nearby instead of being left behind forever.
const FOLLOW_START := 120.0
const FOLLOW_STOP := 88.0
const FOLLOW_MAX_SPEED := 215.0
const CATCH_UP_DIST := 700.0

var _following := false


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("interactable")
	add_to_group("guide_robot")
	_build_dialogue_ui()
	_refresh_power_state()


## Powered-down look: dim grey sprite, no "!" marker, no hover bob.
func _refresh_power_state() -> void:
	if activated:
		sprite.modulate = Color.WHITE
		bang_label.visible = not _talked_before
		interact_label = "صحبت با ربات راهنما"
	else:
		sprite.modulate = Color(0.45, 0.48, 0.55)
		bang_label.visible = false
		interact_label = "مونتاژ و فعال‌کردن ربات راهنما" \
			if parts_found >= parts_needed \
			else "بررسی ربات راهنمای خاموش"


func set_parts_found(found: int) -> void:
	parts_found = found
	_refresh_power_state()


func is_activated() -> bool:
	return activated


func _physics_process(_delta: float) -> void:
	if not activated:
		velocity = Vector2.ZERO
		return
	if _open:
		velocity = Vector2.ZERO
		return
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var delta := player.global_position - global_position
	var dist := delta.length()
	if dist > CATCH_UP_DIST:
		global_position = player.global_position + Vector2(-95, 25)
		velocity = Vector2.ZERO
		return
	if _following and dist < FOLLOW_STOP:
		_following = false
	elif not _following and dist > FOLLOW_START:
		_following = true
	if _following:
		var speed := clampf((dist - FOLLOW_STOP) * 2.2, 55.0, FOLLOW_MAX_SPEED)
		velocity = delta.normalized() * speed
		move_sector = sector8(velocity)
		sprite.flip_h = delta.x < 0.0
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * _delta)
	move_and_slide()


func _process(delta: float) -> void:
	_bob_time += delta
	var target_lean := 0.0
	if velocity.length() > 10.0 and "_" in move_sector:
		target_lean = signf(velocity.x) * 0.09
	_lean = lerpf(_lean, target_lean, minf(delta * 8.0, 1.0))
	sprite.rotation = _lean
	if activated:
		sprite.position.y = -6.0 + sin(_bob_time * 2.2) * 2.5
		bang_label.position.y = -44.0 + sin(_bob_time * 3.0) * 2.0
	else:
		sprite.position.y = -2.0
	queue_redraw()
	if _open and _chars_shown < float(_current_line().length()):
		_chars_shown = minf(_chars_shown + TYPE_SPEED * delta,
			float(_current_line().length()))
		_text_label.visible_characters = int(_chars_shown)
		_update_hint()


## Soft cyan hover ring under the robot; brighter while highlighted.
func _draw() -> void:
	var pulse := 0.55 + 0.25 * sin(_bob_time * 3.0)
	if not activated:
		pulse *= 0.35
	var alpha := pulse if _highlighted else pulse * 0.55
	var points := PackedVector2Array()
	for i in 33:
		var a := TAU * float(i) / 32.0
		points.append(Vector2(cos(a) * 20.0, 14.0 + sin(a) * 7.0))
	draw_polyline(points, Color(0.25, 0.85, 1.0, alpha), 2.0, true)


func set_highlighted(highlighted: bool) -> void:
	_highlighted = highlighted
	if highlighted:
		sprite.modulate = Color(1.35, 1.3, 1.1)
	else:
		_refresh_power_state()


func interact() -> void:
	if _open:
		return
	if not activated:
		if parts_found >= parts_needed:
			_activate()
		else:
			_show_missing_parts()
		return
	_lines = [GREETING_REPEAT if _talked_before else GREETING_FIRST]
	_after_lines = "choices"
	_choosing = false
	_line_index = 0
	_open = true
	_opened_msec = Time.get_ticks_msec()
	_panel.visible = true
	_show_line()
	_freeze_player(true)
	_play_blip()


static func _fa_digit(n: int) -> String:
	return "۰۱۲۳۴۵۶۷۸۹"[n] if n >= 0 and n <= 9 else str(n)


## Body examined before all parts are found: report progress and
## where the missing kinds of parts belong (no follow, no talk).
func _show_missing_parts() -> void:
	_lines = [
		"بدن ربات راهنماست، خاموش و بی‌حرکت. روی بدنه‌اش نوشته: «در صورت خاموشی، قطعات را از بخش مهندسی جمع کنید: باتری، پردازنده و سرووی حرکتی.»",
		"تا حالا %s از %s قطعه رو پیدا کردی. باتری باید کنار شارژرها باشه، پردازنده نزدیک کنسول‌ها و سروو کنار جعبه‌ابزارها؛ هر سه رو که آوردی، دوباره با E مونتاژش کن." % [
			_fa_digit(parts_found), _fa_digit(parts_needed)],
	]
	_after_lines = "close"
	_choosing = false
	_line_index = 0
	_open = true
	_opened_msec = Time.get_ticks_msec()
	_panel.visible = true
	_show_line()
	_freeze_player(true)
	_play_blip()


## All parts installed: wake up, thank the player, start following.
func _activate() -> void:
	activated = true
	# Parts are installed in the robot now: they leave the backpack.
	for part_id in ["guide_battery", "guide_processor", "guide_servo"]:
		get_node("/root/Inventory").remove(part_id, 1)
	_refresh_power_state()
	guide_activated.emit()
	_lines = ACTIVATION_LINES.duplicate()
	_after_lines = "choices"
	_choosing = false
	_line_index = 0
	_open = true
	_opened_msec = Time.get_ticks_msec()
	_panel.visible = true
	_show_line()
	_freeze_player(true)
	_play_blip()


func is_dialogue_open() -> bool:
	return _open


func _current_line() -> String:
	if _line_index < 0 or _line_index >= _lines.size():
		return ""
	return _lines[_line_index]


func _show_line() -> void:
	_choosing = false
	_asking = false
	_choices_box.visible = false
	_input_row.visible = false
	_panel.offset_top = -112.0
	_chars_shown = 0.0
	_text_label.text = _current_line()
	_text_label.visible_characters = 0
	_update_hint()


func _update_hint() -> void:
	if _chars_shown < float(_current_line().length()):
		_hint_label.text = "E / کلیک: نمایش کامل متن"
	elif _line_index >= _lines.size() - 1:
		_hint_label.text = "E / کلیک: پایان گفت‌وگو  ▼"
	else:
		_hint_label.text = "E / کلیک: ادامه  ▼"


func _advance() -> void:
	if not _open:
		return
	# The same E press that opened the dialogue must not skip line one.
	if Time.get_ticks_msec() - _opened_msec < 250:
		return
	if _chars_shown < float(_current_line().length()):
		_chars_shown = float(_current_line().length())
		_text_label.visible_characters = -1
		_update_hint()
		return
	_line_index += 1
	_play_blip()
	if _line_index >= _lines.size():
		if _after_lines == "choices":
			_show_choices()
		else:
			_close()
	else:
		_show_line()


func is_choosing() -> bool:
	return _open and _choosing


## Question list: the player picks what to ask, the robot answers.
func _show_choices() -> void:
	_choosing = true
	_asking = false
	_panel.offset_top = -312.0
	_text_label.text = "چی رو می‌خوای بدونی؟ ازم بپرس:"
	_text_label.visible_characters = -1
	_input_row.visible = false
	_choices_box.visible = true
	_hint_label.text = "روی سؤال کلیک کن یا کلید ۱ تا ۷ رو بزن"


func _choose(index: int) -> void:
	if not is_choosing() or index < 0 or index >= CHOICES.size():
		return
	_play_blip()
	if index == 5:
		_show_ask()
		return
	var choice: Dictionary = CHOICES[index]
	if index == CHOICES.size() - 1:
		_after_lines = "close"
	else:
		_after_lines = "choices"
	if index == 4:
		_lines = FIRST_LINES.duplicate()
	else:
		_lines = []
		for line in choice["lines"]:
			_lines.append(str(line))
	_line_index = 0
	_opened_msec = Time.get_ticks_msec()
	_show_line()


func is_asking() -> bool:
	return _open and _asking


## Free-text question mode: type, press Enter, get a rule-based answer.
func _show_ask() -> void:
	_choosing = false
	_asking = true
	_panel.offset_top = -150.0
	_choices_box.visible = false
	_text_label.text = "سؤالت رو تایپ کن، جواب می‌دم:"
	_text_label.visible_characters = -1
	_hint_label.text = "Enter: بپرس"
	_input_row.visible = true
	_line_edit.text = ""
	_line_edit.grab_focus()


func _submit_question(question: String) -> void:
	var q := question.strip_edges()
	if q.is_empty():
		return
	_play_blip()
	_lines = [_answer_for(q)]
	_after_lines = "choices"
	_line_index = 0
	_opened_msec = Time.get_ticks_msec()
	_show_line()


## Normalize Persian text for keyword matching: Arabic letter forms,
## ZWNJ, punctuation and Latin case all collapse to one shape.
static func _normalize(text: String) -> String:
	var t := text.to_lower()
	t = t.replace("ي", "ی").replace("ك", "ک").replace("ة", "ه")
	t = t.replace("‌", " ").replace("ـ", "")
	for p in ["؟", "?", "!", ".", "،", ",", ":", "؛", ";", "«", "»", "\"", "'"]:
		t = t.replace(p, " ")
	return t


## Highest-scoring rule wins; longer (phrase) keywords score more.
func _answer_for(question: String) -> String:
	var dynamic := _dynamic_answer(_normalize(question))
	if dynamic != "":
		return dynamic
	var q := _normalize(question)
	var best_score := 0
	var best := FALLBACK_ANSWER
	for rule in RULES:
		var score := 0
		for key in rule["keys"]:
			var k := _normalize(str(key))
			if q.contains(k):
				score += 1 + k.length() / 6
		if score > best_score:
			best_score = score
			best = str(rule["answer"])
	return best


## ---- Live map knowledge (offline, reads the actual scene) ----
## The robot is wired to the level: it scans interactables, enemies,
## areas and mission state at question time, so answers always match
## where things really are right now.

func _level() -> Node:
	var p := get_parent()
	return p if p != null and p.has_method("_area_name_at") else null


func _area_of(pos: Vector2) -> String:
	var level := _level()
	if level != null:
		return str(level.call("_area_name_at", pos))
	# Standalone room launchers: the room node carries AREA_NAME.
	var parent := get_parent()
	if parent != null:
		var room: Node = parent.get_node_or_null("Room")
		if room == null:
			for child in parent.get_children():
				if child.get("AREA_NAME") != null:
					room = child
					break
		if room != null and room.get("AREA_NAME") != null:
			return str(room.get("AREA_NAME"))
	return "نیروگاه"


static func _direction_name(delta: Vector2) -> String:
	if delta.length() < 24.0:
		return "همین کنار تو"
	var names := ["شرق", "جنوب شرقی", "جنوب", "جنوب غربی",
		"غرب", "شمال غربی", "شمال", "شمال شرقی"]
	var idx := int(round(delta.angle() / (PI / 4.0))) % 8
	return "سمت " + names[(idx + 8) % 8]


static func _steps(dist: float) -> int:
	return maxi(1, int(round(dist / 24.0)))


static func _fa(n: int) -> String:
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	var out := ""
	for ch in str(n):
		out += digits[int(ch)] if ch.is_valid_int() else ch
	return out


func _describe(node: Node2D, from: Vector2) -> String:
	var label := str(node.get("interact_label"))
	if label == "" or label == "<null>":
		label = node.name
	var delta := node.global_position - from
	return "%s در %s، %s تو و حدود %s قدم فاصله داره" % [
		label, _area_of(node.global_position),
		_direction_name(delta), _fa(_steps(delta.length()))]


static func _fa_float(v: float) -> String:
	var s := ("%.1f" % v).replace(".", "٫")
	var out := ""
	for ch in s:
		out += _fa(int(ch)) if ch.is_valid_int() else ch
	return out


## Answers generated from the puzzle spec constants (auto-updating).
func _puzzle_answer(q: String) -> String:
	var medbay: Variant = MEDBAY_PUZZLES
	var lab: Variant = LAB_PUZZLES
	if medbay != null:
		if q.contains("دوز") or q.contains("میلی") or q.contains("مسکن") \
				or q.contains("ضدالتهاب") or q.contains("تثبیت"):
			var parts: Array[String] = []
			for c in medbay.get("COMPOUNDS"):
				parts.append("%s %s میلی‌گرم" % [c["name"], _fa(int(c["dose"]))])
			return "دوزها از روی نسخه: " + "، ".join(parts) \
				+ ". ترتیب ریختن هم همینه که گفتم."
		if q.contains("دارو") or q.contains("نسخه") or q.contains("سرنخ"):
			var clues: Array[String] = []
			for clue_id in medbay.get("CLUES"):
				clues.append(str(medbay.get("CLUES")[clue_id]["title"]))
			var order: Array[String] = []
			for c in medbay.get("COMPOUNDS"):
				order.append(str(c["name"]))
			return "دارو رو به ترتیب %s بساز. سرنخ دوز هر کدوم اینجاست: %s. نزدیک کابینت داروها با S نمای اول‌شخص باز می‌شه." % [
				"، ".join(order), "، ".join(clues)]
		if q.contains("شیر") or q.contains("فشار"):
			var parts2: Array[String] = []
			for vid in medbay.call("valve_order"):
				var v: Dictionary = medbay.get("VALVES")[vid]
				parts2.append("%s (%s بار)" % [v["name"], _fa_float(float(v["pressure"]))])
			return "شیرها رو از کم‌فشار به پرفشار باز کن: " \
				+ "، بعد ".join(parts2) \
				+ ". ترتیب اشتباه جهش فشار می‌ده و باید از اول شروع کنی."
	if lab != null:
		var colour_names: Array[String] = []
		for letter in lab.get("LIGHT_ORDER"):
			colour_names.append(str(lab.get("COLOURS")[letter]["name"]))
		if q.contains("نور") or q.contains("لیزر") or q.contains("آینه") \
				or q.contains("فیلتر"):
			var mirrors: Array[String] = []
			for i in lab.get("MIRROR_CELLS").size():
				var cell: Vector2i = lab.get("MIRROR_CELLS")[i]
				mirrors.append("آینه‌ی %s روی %s" % [
					lab.get("MIRROR_NAMES")[i],
					str(lab.get("MIRRORS_SOLVED")[cell])])
			return "نور باید از فیلترها به ترتیب %s رد بشه تا به حسگر برسه. چیدمان درست آینه‌ها: %s." % [
				"، ".join(colour_names), "، ".join(mirrors)]
		if q.contains("چیپ") or q.contains("تراشه"):
			var chips: Array[String] = []
			for letter in lab.get("LIGHT_ORDER"):
				chips.append("%s: %s" % [
					lab.get("COLOURS")[letter]["name"],
					lab.get("CHIP_LOGS")[letter]["beats"]])
			return "چیپ‌ها رو به ترتیب %s توی ردیاب بذار. ریتم هر کدوم: %s. چیپ %s تقلبیه، استفاده‌ش نکن." % [
				"، ".join(colour_names), "؛ ".join(chips),
				lab.get("COLOURS")["X"]["name"]]
		if q.contains("گاوصندوق") or q.contains("ریتم") or q.contains("ضربه"):
			var words := {"S": "کوتاه", "L": "بلند", "M": "متوسط"}
			var seq: Array[String] = []
			for t in lab.get("TARGET"):
				seq.append(words[t])
			return "ریتم درِ گاوصندوق اینه: %s. همون ریتمی که از چیپ‌ها شنیدی رو روی در بزن؛ پشتش نمونه‌ی صفره." % "، ".join(seq)
		if q.contains("آزمایشگاه") or q.contains("معما"):
			return "آزمایشگاه سه معمای زنجیره‌ای داره: اول نور با ترتیب رنگ %s، بعد چیپ‌ها و ریتمشون، آخر درِ گاوصندوق با همون ریتم." % "، ".join(colour_names)
	return ""


func _dynamic_answer(q: String) -> String:
	var puzzle := _puzzle_answer(q)
	if puzzle != "":
		return puzzle
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null:
		return ""
	var here := player.global_position

	# Where am I?
	if q.contains("کجام") or q.contains("کجا هستم") or q.contains("اینجا کجاست"):
		return "الان توی %s هستی. منم دنبالت میام، %s تو." % [
			_area_of(here), _direction_name(global_position - here)]

	# Inventory / battery.
	if q.contains("موجودی") or q.contains("چی دارم") or q.contains("باتریم"):
		var inv: Dictionary = player.get("inventory")
		var parts: Array[String] = []
		for item_id in inv:
			parts.append("%s ×%d" % [str(item_id), int(inv[item_id])])
		var bag := "، ".join(parts) if not parts.is_empty() else "فعلاً چیزی برنداشتی"
		return "موجودی‌ت: %s. شارژ باتری‌ت هم %s درصده." % [
			bag, _fa(int(player.get("battery")))]

	# Enemies right now.
	if q.contains("دشمن") or q.contains("نگهبان کجاست"):
		var enemies := get_tree().get_nodes_in_group("enemies")
		if enemies.is_empty():
			return "الان هیچ ربات نگهبانی توی سفینه فعال نیست؛ خیالت راحت."
		var nearest: Node2D = null
		var best := INF
		for e in enemies:
			var d := (e as Node2D).global_position.distance_to(here)
			if d < best:
				best = d
				nearest = e
		return "نزدیک‌ترین ربات نگهبان در %s، %s تو و حدود %s قدم فاصله داره. با Q رادار بزن تا روی نقشه ببینیش." % [
			_area_of(nearest.global_position),
			_direction_name(nearest.global_position - here), _fa(_steps(best))]

	# Mission progress.
	if q.contains("پیشرفت") or q.contains("تا کجا") or q.contains("وضعیت ماموریت") \
			or q.contains("وضعیت مأموریت"):
		var level := _level()
		var host: Node = level if level != null else get_parent()
		if host == null:
			return ""
		var medbay: Node = host.get_node_or_null("MedbayMissions")
		if medbay == null:
			medbay = host.get_node_or_null("Mission")
		if medbay == null or not bool(medbay.get("_active")):
			return "مأموریت‌ها هنوز شروع نشدن؛ از منوی اصلی بازی رو شروع کن."
		var stage := int(medbay.get("stage"))
		var clues: Dictionary = medbay.get("clues_found")
		var found := 0
		for k in clues:
			if bool(clues[k]):
				found += 1
		var valves: Array = medbay.get("valves_opened")
		if stage == 0:
			return "مأموریت اول، ساخت دارو: تا حالا %s از ۳ سرنخ دوز رو پیدا کردی. دارو رو توی کابینت بخش پزشکی بساز." % _fa(found)
		if stage == 1:
			return "دارو رو خوردی؛ حالا مأموریت دومه: %s از ۳ شیر فشار رو باز کردی. ترتیب کم به زیاد یادت نره." % _fa(valves.size())
		return "هر دو مأموریت پزشکی تموم شده؛ نوبت معماهای آزمایشگاهه: نور، چیپ‌ها، گاوصندوق."

	# What is inside a named area?
	var level := _level()
	if level != null and (q.contains("چیه") or q.contains("چی هست") or q.contains("چی توشه")):
		for area in level.get("AREAS"):
			var area_name := str(area["name"])
			if q.contains(_normalize(area_name)) or (
					area_name.contains("آزمایشگاه") and q.contains("ازمایشگاه")) or (
					area_name.contains("پزشکی") and q.contains("پزشکی")):
				var rect: Rect2 = area["rect"]
				var scaled := Rect2(rect.position * 3.0, rect.size * 3.0)
				var inside: Array[String] = []
				for node in get_tree().get_nodes_in_group("interactable"):
					if node == self:
						continue
					var n2 := node as Node2D
					if n2 != null and scaled.has_point(n2.global_position):
						var label := str(n2.get("interact_label"))
						if label != "" and label != "<null>" \
								and not inside.has(label):
							inside.append(label)
				if inside.is_empty():
					return "توی %s چیز قابل تعاملی پیدا نمی‌کنم." % area_name
				return "توی %s این‌ها هست: %s." % [area_name, "، ".join(inside)]

	# Where is a specific thing? / nearest thing?
	var wants_place := q.contains("کجاست") or q.contains("کجا هست") \
		or q.contains("نزدیک") or q.contains("پیدا کنم")
	if wants_place:
		var candidates: Array = []
		for node in get_tree().get_nodes_in_group("interactable"):
			if node != self and node is Node2D:
				candidates.append(node)
		if candidates.is_empty():
			return "الان هیچ آیتم یا دستگاه قابل تعاملی توی سفینه فعال نیست؛ مأموریت‌ها که شروع بشن جاشون رو بهت می‌گم."
		# Match by words of the question against labels/names.
		var matched: Array = []
		for node in candidates:
			var hay := _normalize(str(node.get("interact_label")) + " " + node.name)
			for word in q.split(" "):
				if word.length() >= 3 and hay.contains(word):
					matched.append(node)
					break
		var pool: Array = matched if not matched.is_empty() else candidates
		pool.sort_custom(func(a: Node2D, b: Node2D) -> bool:
			return a.global_position.distance_to(here) \
				< b.global_position.distance_to(here))
		var first: Node2D = pool[0]
		if matched.is_empty() and not q.contains("نزدیک"):
			return ""
		return _describe(first, here) + "."
	return ""


func _close() -> void:
	_open = false
	_choosing = false
	_asking = false
	if activated:
		_talked_before = true
		bang_label.visible = false
	_panel.visible = false
	_freeze_player(false)
	dialogue_finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _open or _asking:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT \
				and not _choosing:
			_advance()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if _choosing:
			var number := key.keycode - KEY_1
			if number >= 0 and number < CHOICES.size():
				_choose(number)
				get_viewport().set_input_as_handled()
		elif key.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_advance()
			get_viewport().set_input_as_handled()


func _freeze_player(frozen: bool) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	player.set("input_frozen", frozen)
	if frozen:
		player.set("velocity", Vector2.ZERO)
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if frozen and hud != null and hud.has_method("hide_prompt"):
		hud.hide_prompt()


func _play_blip() -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play") \
			and audio.has_method("has_sound") and audio.has_sound("blip"):
		audio.play("blip")


## Space-themed dialogue box pinned to the bottom of the screen:
## deep-navy translucent panel, cyan frame and glow, robot portrait,
## name plate, RTL Persian text with a typewriter reveal.
func _build_dialogue_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 30
	add_child(_layer)

	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -312.0
	_panel.offset_right = 312.0
	_panel.offset_top = -112.0
	_panel.offset_bottom = -10.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.04, 0.11, 0.93)
	style.border_color = Color(0.25, 0.85, 1.0, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0.1, 0.6, 0.9, 0.45)
	style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", style)
	_layer.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 9)
	margin.add_theme_constant_override("margin_bottom", 8)
	_panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	# Portrait in its own glowing frame (sits on the right in RTL flow).
	var portrait_frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.03, 0.1, 0.2, 0.9)
	frame_style.border_color = Color(0.25, 0.85, 1.0, 0.8)
	frame_style.set_border_width_all(1)
	frame_style.set_corner_radius_all(8)
	portrait_frame.add_theme_stylebox_override("panel", frame_style)
	portrait_frame.custom_minimum_size = Vector2(72, 72)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(portrait_frame)
	var portrait := TextureRect.new()
	portrait.texture = ROBOT_TEXTURE
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_frame.add_child(portrait)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	row.add_child(column)

	_name_label = Label.new()
	_name_label.text = "◈ " + ROBOT_NAME + " ◈"
	_name_label.add_theme_font_override("font", FONT_BOLD)
	_name_label.add_theme_font_size_override("font_size", 15)
	_name_label.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
	_name_label.text_direction = Control.TEXT_DIRECTION_RTL
	column.add_child(_name_label)

	_text_label = Label.new()
	_text_label.add_theme_font_override("font", FONT_REGULAR)
	_text_label.add_theme_font_size_override("font_size", 14)
	_text_label.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.text_direction = Control.TEXT_DIRECTION_RTL
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.add_theme_font_override("font", FONT_REGULAR)
	_hint_label.add_theme_font_size_override("font_size", 11)
	_hint_label.add_theme_color_override("font_color", Color(0.55, 0.75, 0.9))
	_hint_label.text_direction = Control.TEXT_DIRECTION_RTL
	column.add_child(_hint_label)

	# Question buttons, shown while the player picks what to ask.
	_choices_box = VBoxContainer.new()
	_choices_box.visible = false
	_choices_box.add_theme_constant_override("separation", 4)
	column.add_child(_choices_box)
	for i in CHOICES.size():
		var button := Button.new()
		button.text = "%d. %s" % [i + 1, str(CHOICES[i]["label"])]
		button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		button.text_direction = Control.TEXT_DIRECTION_RTL
		button.add_theme_font_override("font", FONT_REGULAR)
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.04, 0.12, 0.24, 0.9)
		normal.border_color = Color(0.25, 0.7, 0.95, 0.7)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.content_margin_right = 10.0
		normal.content_margin_left = 10.0
		normal.content_margin_top = 3.0
		normal.content_margin_bottom = 3.0
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.08, 0.25, 0.45, 0.95)
		hover.border_color = Color(0.45, 0.9, 1.0, 1.0)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.pressed.connect(_choose.bind(i))
		_choices_box.add_child(button)

	# Free-text question row (offline rule-based answers).
	_input_row = HBoxContainer.new()
	_input_row.visible = false
	_input_row.add_theme_constant_override("separation", 8)
	column.add_child(_input_row)
	_line_edit = LineEdit.new()
	_line_edit.placeholder_text = "سؤالت رو اینجا تایپ کن…"
	_line_edit.text_direction = Control.TEXT_DIRECTION_RTL
	_line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line_edit.add_theme_font_override("font", FONT_REGULAR)
	_line_edit.add_theme_font_size_override("font_size", 14)
	_line_edit.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	var edit_style := StyleBoxFlat.new()
	edit_style.bg_color = Color(0.04, 0.12, 0.24, 0.95)
	edit_style.border_color = Color(0.25, 0.85, 1.0, 0.9)
	edit_style.set_border_width_all(1)
	edit_style.set_corner_radius_all(6)
	edit_style.content_margin_right = 10.0
	edit_style.content_margin_left = 10.0
	edit_style.content_margin_top = 5.0
	edit_style.content_margin_bottom = 5.0
	_line_edit.add_theme_stylebox_override("normal", edit_style)
	_line_edit.add_theme_stylebox_override("focus", edit_style)
	_line_edit.text_submitted.connect(_submit_question)
	_input_row.add_child(_line_edit)
	var ask_button := Button.new()
	ask_button.text = "بپرس"
	ask_button.add_theme_font_override("font", FONT_BOLD)
	ask_button.add_theme_font_size_override("font_size", 13)
	ask_button.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
	ask_button.pressed.connect(
		func() -> void: _submit_question(_line_edit.text))
	_input_row.add_child(ask_button)

	var close_button := Button.new()
	close_button.text = "✕"
	close_button.flat = true
	close_button.add_theme_font_override("font", FONT_BOLD)
	close_button.add_theme_font_size_override("font_size", 14)
	close_button.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_button.pressed.connect(_close)
	row.add_child(close_button)

## 8-way travel sector name for a heading vector (director rule
## 2026-01-01: every character moves in 8 directions). Pure helper.
static func sector8(v: Vector2) -> String:
	if v.length() < 0.001:
		return "down"
	var names := ["right", "down_right", "down", "down_left",
		"left", "up_left", "up", "up_right"]
	var idx := int(round(v.angle() / (PI / 4.0))) % 8
	if idx < 0:
		idx += 8
	return names[idx]
