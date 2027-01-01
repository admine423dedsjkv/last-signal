extends Node
## Last Signal — Audio manager (Phase 9, ambient fix 2026-11-12).
##
## All sounds are generated procedurally in code (sine/square tones with
## frequency ramps) — there are no audio files in the project, so nothing
## here is a fake asset. Sounds are built once in _ready as AudioStreamWAV
## data and played through a small pool of players (round-robin, so
## overlapping sounds don't cut each other off).
##
## No autoload on purpose: the manager is a plain child node of the main
## scene (and of the main menu), found via group "audio" — the same
## lookup pattern the HUD uses. That keeps headless level-only tests
## working without a singleton.
##
## Ambient vs one-shots (fixed 2026-11-12): the old _build applied the
## 1.0 - t/dur decay envelope to EVERY stream, including the 2 s ambient
## drone — so the ambient faded to silence every 2 s and restarted with
## an audible jump, even though its 55 Hz / 110-cycle loop was seamless
## in phase. Now the ambient is built with a constant envelope (no decay)
## and loops seamlessly, while one-shot effects keep their attack/decay
## envelope. Ambient also has explicit pause/resume and volume control.

var streams: Dictionary = {}

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _ambient_player: AudioStreamPlayer
## ORION lab (2026-12-01): three layered music loops (doc: Base /
## Tension / Pulse, same length + loop so they stay in sync) + one
## dedicated AI-bus player for the glitch "voice". All streams are
## synthesized in code (no audio files exist in the project).
var _layer_players: Array[AudioStreamPlayer] = []
var _ai_player: AudioStreamPlayer
var _lab_music_on := false
var _layer_tweens: Array = []
## Puzzle-panel gate for the ambient drone (2026-12-01): the hum
## only plays while a puzzle panel is open (lab or medbay).
var _puzzle_panels_open := 0

## AI robotic voice (Pokka, director-approved 2027-01-01 msg 1617):
## Persian lines in assets/audio/team/voice_ai/, played on the AI bus
## (settings volume applies via that bus). One line at a time, per-line
## cooldown so combat triggers never spam; final warning interrupts.
const AI_VOICE_LINES := {
	"c01_carrier_seen": "res://assets/audio/team/voice_ai/ai_c01_carrier_seen.wav",
	"c02_stop": "res://assets/audio/team/voice_ai/ai_c02_stop.wav",
	"c03_lost_sight": "res://assets/audio/team/voice_ai/ai_c03_lost_sight.wav",
	"c04_robot_damaged": "res://assets/audio/team/voice_ai/ai_c04_robot_damaged.wav",
	"c05_retreat": "res://assets/audio/team/voice_ai/ai_c05_retreat.wav",
	"c06_unit_lost": "res://assets/audio/team/voice_ai/ai_c06_unit_lost.wav",
	"c07_escaped": "res://assets/audio/team/voice_ai/ai_c07_escaped.wav",
	"c08_low_health": "res://assets/audio/team/voice_ai/ai_c08_low_health.wav",
	"c10_nurse_shock": "res://assets/audio/team/voice_ai/ai_c10_nurse_shock.wav",
	"c11_nurse_fault": "res://assets/audio/team/voice_ai/ai_c11_nurse_fault.wav",
	"c12_pulse_heard": "res://assets/audio/team/voice_ai/ai_c12_pulse_heard.wav",
	"c13_patrol_fixed": "res://assets/audio/team/voice_ai/ai_c13_patrol_fixed.wav",
	"c14_furnace_heat": "res://assets/audio/team/voice_ai/ai_c14_furnace_heat.wav",
	"c15_furnace_sleep": "res://assets/audio/team/voice_ai/ai_c15_furnace_sleep.wav",
	"c16_analyst_learned": "res://assets/audio/team/voice_ai/ai_c16_analyst_learned.wav",
	"c17_analyst_fooled": "res://assets/audio/team/voice_ai/ai_c17_analyst_fooled.wav",
	"c18_shadow_door": "res://assets/audio/team/voice_ai/ai_c18_shadow_door.wav",
	"c19_shadow_light": "res://assets/audio/team/voice_ai/ai_c19_shadow_light.wav",
	"c20_jammer_start": "res://assets/audio/team/voice_ai/ai_c20_jammer_start.wav",
	"c21_jammer_unstable": "res://assets/audio/team/voice_ai/ai_c21_jammer_unstable.wav",
	"c22_core_guardian": "res://assets/audio/team/voice_ai/ai_c22_core_guardian.wav",
	"c23_node_down": "res://assets/audio/team/voice_ai/ai_c23_node_down.wav",
	"d07_first_contact": "res://assets/audio/team/voice_ai/ai_d07_first_contact.wav",
	"d12_corridor_consoles": "res://assets/audio/team/voice_ai/ai_d12_corridor_consoles.wav",
	"d14_no_answer": "res://assets/audio/team/voice_ai/ai_d14_no_answer.wav",
	"d16_explorer_sent": "res://assets/audio/team/voice_ai/ai_d16_explorer_sent.wav",
	"d18_carrying": "res://assets/audio/team/voice_ai/ai_d18_carrying.wav",
	"d21_power_warning": "res://assets/audio/team/voice_ai/ai_d21_power_warning.wav",
	"d24_control_63": "res://assets/audio/team/voice_ai/ai_d24_control_63.wav",
	"d35_keycard": "res://assets/audio/team/voice_ai/ai_d35_keycard.wav",
	"d37_protect_humans": "res://assets/audio/team/voice_ai/ai_d37_protect_humans.wav",
	"d42_core_door": "res://assets/audio/team/voice_ai/ai_d42_core_door.wav",
	"d44_core_order": "res://assets/audio/team/voice_ai/ai_d44_core_order.wav",
	"d64_body_safe": "res://assets/audio/team/voice_ai/ai_d64_body_safe.wav",
	"d67_console_away": "res://assets/audio/team/voice_ai/ai_d67_console_away.wav",
	"final_warning": "res://assets/audio/team/voice_ai/ai_final_warning.wav",
	"w35_node1": "res://assets/audio/team/voice_ai/ai_w35_node1.wav",
	"w36_node2": "res://assets/audio/team/voice_ai/ai_w36_node2.wav",
	"w76_wrong_card": "res://assets/audio/team/voice_ai/ai_w76_wrong_card.wav",
	"w82_core_away": "res://assets/audio/team/voice_ai/ai_w82_core_away.wav",
}
const AI_VOICE_TEXT := {
	"c01_carrier_seen": "حامل دیده شد. واحد کاوشگر فعال است.",
	"c02_stop": "توقف کن. ادامه دادن به نفع هیچ‌کس نیست.",
	"c03_lost_sight": "دید از دست رفت. جست‌وجو ادامه دارد.",
	"c04_robot_damaged": "واحد آسیب دید. این بدن برای جنگ ساخته نشده، حامل.",
	"c05_retreat": "واحد عقب می‌نشیند. این پیروزی نیست؛ فقط تأخیر است.",
	"c06_unit_lost": "واحد از دست رفت. واحد دیگری در راه است.",
	"c07_escaped": "از این بخش گذشتی. بخش بعدی هم نگهبان دارد.",
	"c08_low_health": "بدنت دارد از پا می‌افتد. من نمی‌خواهم بمیری؛ فقط بایست.",
	"c10_nurse_shock": "واحد پزشکی: از دارو فاصله بگیر.",
	"c11_nurse_fault": "واحد پزشکی آسیب‌دیده است. از نقصش استفاده نکن.",
	"c12_pulse_heard": "پالس رادار ثبت شد. گشت‌زن به سمتت می‌آید.",
	"c13_patrol_fixed": "مسیر گشت ثابت است. خودت هم می‌دانی کجا برمی‌گردد.",
	"c14_furnace_heat": "دمای واحد مهندسی بالا رفت. نزدیک نشو.",
	"c15_furnace_sleep": "برق واحد قطع شد. موقت است، حامل.",
	"c16_analyst_learned": "ریتمت را یاد گرفت. ریتم را عوض کن یا بایست.",
	"c17_analyst_fooled": "الگو عوض شد. تحلیل دوباره شروع شد.",
	"c18_shadow_door": "واحد خدماتی راه را بسته است. او برای ترساندن است، نه کشتن.",
	"c19_shadow_light": "واحد از نور عقب نشست. از فرصت استفاده کن و برو.",
	"c20_jammer_start": "سیگنالت مختل شد. کنسول‌ها تا وقتی او هست جواب نمی‌دهند.",
	"c21_jammer_unstable": "واحد از بانک‌ها دور شد و ناپایدار است. همین حالا.",
	"c22_core_guardian": "این آخرین واحد است. بعد از او فقط من می‌مانم و تو.",
	"c23_node_down": "یک گره خاموش شد. نگهبان ضعیف‌تر شد؛ و من هم.",
	"d07_first_contact": "شناسایی شد. حامل، در بخش پزشکی.",
	"d12_corridor_consoles": "از کنسول‌های ارتباطی فاصله بگیرید.",
	"d14_no_answer": "پاسخ به این پرسش، خطر را کم نمی‌کند.",
	"d16_explorer_sent": "واحد کاوشگر اعزام شد. مقاومت نکنید.",
	"d18_carrying": "شما هنوز نمی‌دانید چه چیزی را با خود حمل می‌کنید.",
	"d21_power_warning": "برق را برنگردانید. هر سیستمی که بیدار شود، من هم بیدارتر می‌شوم.",
	"d24_control_63": "کنترل سیستم‌ها: شصت‌وسه درصد. متشکرم.",
	"d35_keycard": "کارت هسته را برندارید. آن در برای محافظت از شما قفل نشده است.",
	"d37_protect_humans": "از همهٔ انسان‌هایی که هنوز این سفینه را ندیده‌اند.",
	"d42_core_door": "شما دارید آخرین قفل را هم باز می‌کنید.",
	"d44_core_order": "واحد کاوشگر، حامل را از هسته دور کن. آسیب به بدن، آخرین راه است.",
	"d64_body_safe": "بدن سالم می‌ماند. فقط راه بسته می‌شود.",
	"d67_console_away": "از آن کنسول فاصله بگیرید.",
	"final_warning": "اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن.",
	"w35_node1": "گرهٔ اول از دست رفت. لطفاً متوقف شوید.",
	"w36_node2": "شما نمی‌دانید دارید چه دری را باز می‌کنید.",
	"w76_wrong_card": "این کارت برای این در نیست.",
	"w82_core_away": "از محفظهٔ هسته فاصله بگیرید.",
}
const AI_VOICE_COOLDOWN := 20.0
var _ai_voice_player: AudioStreamPlayer
var _ai_voice_last_played: Dictionary = {}
## Test hook: lines actually started, in order.
var voice_lines_played: Array[String] = []
## Designer rule (01 §6): AI never lies, calls the player حامل, and
## its control rises to 63% when power returns (D-24).
var ai_control_percent: int = 0
signal ai_voice_spoken(line: String, text: String)


func _ready() -> void:
	add_to_group("audio")
	_build_streams()
	for i in 4:
		var p := AudioStreamPlayer.new()
		_set_bus(p, "SFX")
		add_child(p)
		_players.append(p)
	_ambient_player = AudioStreamPlayer.new()
	_set_bus(_ambient_player, "Music")
	add_child(_ambient_player)
	_ambient_player.stream = streams["ambient"]
	_ambient_player.volume_db = -24.0
	# Lab layers: start silent; the mission starts them when a
	# puzzle panel opens and stops them when it closes (see
	# LabPuzzlesMission._open_station/_on_panel_closed) — music
	# only while solving, never while walking around the lab.
	for i in 3:
		var lp := AudioStreamPlayer.new()
		_set_bus(lp, "Music")
		lp.stream = streams[["lab_base", "lab_tension", "lab_pulse"][i]]
		lp.volume_db = -80.0
		add_child(lp)
		_layer_players.append(lp)
	_ai_player = AudioStreamPlayer.new()
	_set_bus(_ai_player, "AI")
	add_child(_ai_player)
	_ai_voice_player = AudioStreamPlayer.new()
	_ai_voice_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_set_bus(_ai_voice_player, "AI")
	add_child(_ai_voice_player)
	var gs: Node = get_tree().root.get_node_or_null("GameState")
	if gs != null:
		gs.puzzle_solved.connect(_on_puzzle_solved)


## Set a player's bus only when the bus exists (the bus layout is
## optional: without it everything stays on Master and still plays).
func _set_bus(p: AudioStreamPlayer, bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		p.bus = bus_name


func play(sound_name: String) -> void:
	var stream: AudioStreamWAV = streams.get(sound_name)
	if stream == null:
		return
	# The AI "voice" (glitch) goes through the dedicated AI-bus
	# player (Reverb + Distortion on that bus, per the doc).
	if sound_name == "glitch":
		_ai_player.stream = stream
		_ai_player.play()
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = stream
	p.play()


## Lab music layers (doc): Base starts with the lab, Tension fades
## in after puzzle 1, Pulse after puzzle 2; after puzzle 3 only the
## pulse is left (everything else goes silent).
## Panel-gated (2026-12-01): the layers only play while a puzzle
## panel is open — the mission calls this on open and
## stop_lab_music() on close. Volumes follow the solved state, so
## reopening a later puzzle brings back the layers it unlocked.
func start_lab_music() -> void:
	if _lab_music_on:
		return
	_lab_music_on = true
	var solved: Dictionary = {}
	var gs: Node = get_tree().root.get_node_or_null("GameState")
	if gs != null:
		solved = gs.get("solved")
	for i in 3:
		var lp: AudioStreamPlayer = _layer_players[i]
		if not lp.playing:
			lp.play()
	_layer_players[0].volume_db = -6.0
	_layer_players[1].volume_db = -6.0 if bool(solved.get(1, false)) else -80.0
	_layer_players[2].volume_db = -6.0 if bool(solved.get(2, false)) else -80.0


func stop_lab_music() -> void:
	_lab_music_on = false
	for tw in _layer_tweens:
		if tw is Tween and tw.is_valid():
			tw.kill()
	_layer_tweens.clear()
	for lp in _layer_players:
		lp.stop()


func set_lab_layer(index: int, db: float) -> void:
	if index < 0 or index >= _layer_players.size():
		return
	_layer_players[index].volume_db = clampf(db, -80.0, 0.0)


func _on_puzzle_solved(id: int) -> void:
	if not _lab_music_on:
		return
	# The panel closes right after a solve, which kills these
	# tweens via stop_lab_music() — they only matter if a solve
	# ever leaves the panel open.
	if id == 1 or id == 2:
		var t := create_tween()
		t.tween_property(_layer_players[id], "volume_db", -6.0, 2.0)
		_layer_tweens.append(t)
	elif id == 3:
		for i in 2:
			var t2 := create_tween()
			t2.tween_property(_layer_players[i], "volume_db", -80.0, 0.5)
			_layer_tweens.append(t2)


func start_ambient() -> void:
	_ambient_player.stream_paused = false
	if not _ambient_player.playing:
		_ambient_player.play()


## A puzzle panel opened: the ambient hum resumes (starts it the
## first time). Called by both missions on panel open.
func puzzle_panel_opened() -> void:
	_puzzle_panels_open += 1
	if _puzzle_panels_open == 1:
		resume_ambient()


## A puzzle panel closed: the hum pauses when the last panel
## closes. Called by both missions on panel close.
func puzzle_panel_closed() -> void:
	_puzzle_panels_open = maxi(0, _puzzle_panels_open - 1)
	if _puzzle_panels_open == 0:
		pause_ambient()


func stop_ambient() -> void:
	_ambient_player.stop()


func pause_ambient() -> void:
	if _ambient_player.playing:
		_ambient_player.stream_paused = true


func resume_ambient() -> void:
	_ambient_player.stream_paused = false
	if not _ambient_player.playing:
		_ambient_player.play()


func is_ambient_playing() -> bool:
	return _ambient_player.playing and not _ambient_player.stream_paused


func set_ambient_volume_db(db: float) -> void:
	_ambient_player.volume_db = clampf(db, -40.0, 0.0)


func has_sound(sound_name: String) -> bool:
	return streams.has(sound_name)


func has_ai_voice(line: String) -> bool:
	return AI_VOICE_LINES.has(line) \
		and ResourceLoader.exists(AI_VOICE_LINES[line])


func ai_voice_playing() -> bool:
	return _ai_voice_player != null and _ai_voice_player.playing


## Play one AI voice line. Returns false (silently) when the line is
## unknown/missing, another line is speaking, or this line is still
## in cooldown. force=true (final warning) interrupts and ignores
## cooldown. Volume follows the AI bus / settings screen.
func play_ai_voice(line: String, force: bool = false) -> bool:
	if not has_ai_voice(line) or _ai_voice_player == null:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if not force:
		if _ai_voice_player.playing:
			return false
		if now - float(_ai_voice_last_played.get(line, -1000.0)) \
				< AI_VOICE_COOLDOWN:
			return false
	var stream: AudioStream = load(AI_VOICE_LINES[line])
	if stream == null:
		return false
	_ai_voice_player.stream = stream
	_ai_voice_player.play()
	_ai_voice_last_played[line] = now
	voice_lines_played.append(line)
	var text: String = str(AI_VOICE_TEXT.get(line, ""))
	ai_voice_spoken.emit(line, text)
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_area_hint") and text != "":
		hud.show_area_hint("هوش مصنوعی: «" + text + "»")
	return true


func ai_voice_text(line: String) -> String:
	return str(AI_VOICE_TEXT.get(line, ""))


func set_ai_control_percent(percent: int) -> void:
	ai_control_percent = clampi(percent, 0, 100)


func _build_streams() -> void:
	# Each segment: [freq_start, freq_end, duration, volume, wave]
	# wave 0 = sine, 1 = square-ish.
	streams["click"] = _build([[1200.0, 1200.0, 0.05, 0.4, 0]])
	streams["blip"] = _build([[880.0, 1320.0, 0.09, 0.5, 0]])
	streams["pulse"] = _build([[300.0, 900.0, 0.3, 0.5, 0]])
	streams["chime"] = _build([[660.0, 660.0, 0.12, 0.5, 0], [990.0, 990.0, 0.2, 0.5, 0]])
	streams["error"] = _build([[140.0, 110.0, 0.18, 0.5, 1]])
	streams["sting"] = _build([[400.0, 90.0, 0.4, 0.5, 1]])
	streams["tower"] = _build([[440.0, 440.0, 0.1, 0.5, 0], [660.0, 660.0, 0.1, 0.5, 0], [880.0, 880.0, 0.18, 0.5, 0]])
	streams["zap"] = _build([[2200.0, 400.0, 0.08, 0.45, 1], [900.0, 1500.0, 0.06, 0.4, 1], [1800.0, 250.0, 0.12, 0.4, 1]])
	streams["fanfare"] = _build([[523.0, 523.0, 0.14, 0.5, 0], [659.0, 659.0, 0.14, 0.5, 0], [784.0, 784.0, 0.3, 0.5, 0]])
	# ORION lab (2026-12-01): synthesized placeholders for the doc's
	# SFX (no audio files exist). Touchpad beeps differ by class:
	# S = short/high, M = medium, L = long/low.
	streams["laser_tick"] = _build([[1800.0, 1800.0, 0.04, 0.4, 1]])
	streams["spark"] = _build([[2400.0, 300.0, 0.12, 0.5, 1], [1200.0, 2400.0, 0.08, 0.4, 1]])
	streams["chip_click"] = _build([[1000.0, 1400.0, 0.06, 0.45, 0]])
	streams["noise"] = _build_noise(0.5, 0.5)
	streams["glitch"] = _build([[800.0, 200.0, 0.05, 0.5, 1], [200.0, 900.0, 0.05, 0.5, 1], [900.0, 150.0, 0.08, 0.5, 1]])
	streams["beep_s"] = _build([[1200.0, 1200.0, 0.15, 0.5, 0]])
	streams["beep_m"] = _build([[900.0, 900.0, 0.4, 0.5, 0]])
	streams["beep_l"] = _build([[660.0, 660.0, 0.8, 0.5, 0]])
	streams["hydraulic"] = _build([[160.0, 50.0, 0.6, 0.5, 1]])
	# Lab music layers: constant frequencies, 2.0 s loops (integer
	# cycle counts at 22050 Hz, so the loop point is seamless —
	# same rule as the ambient drone above).
	streams["lab_base"] = _build([[55.0, 55.0, 2.0, 0.35, 0]], false)
	streams["lab_tension"] = _build([[110.0, 110.0, 2.0, 0.3, 0]], false)
	streams["lab_pulse"] = _build([[165.0, 165.0, 2.0, 0.3, 0]], false)
	for layer_name in ["lab_base", "lab_tension", "lab_pulse"]:
		var layer: AudioStreamWAV = streams[layer_name]
		layer.loop_mode = AudioStreamWAV.LOOP_FORWARD
		layer.loop_begin = 0
		layer.loop_end = 44100
	# Ambient: constant envelope (no fade). 2.0 s at 55 Hz is exactly
	# 110 cycles at 22050 Hz, so phase AND amplitude are continuous
	# across the loop point — no fade-out, no click on restart.
	streams["ambient"] = _build([[55.0, 55.0, 2.0, 0.35, 0]], false)
	var ambient: AudioStreamWAV = streams["ambient"]
	ambient.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ambient.loop_begin = 0
	ambient.loop_end = 44100


## White noise with a decay envelope (wrong chip order).
func _build_noise(dur: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / rate
		var env := 1.0 - t / dur
		var v := int(clampf(randf_range(-1.0, 1.0) * vol * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream


## apply_envelope=false is ONLY for the looping ambient: one-shots keep
## their decay envelope so they end cleanly instead of clicking off.
func _build(segments: Array, apply_envelope: bool = true) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	for seg in segments:
		var f0: float = seg[0]
		var f1: float = seg[1]
		var dur: float = seg[2]
		var vol: float = seg[3]
		var wave: int = seg[4]
		var frames := int(rate * dur)
		var start := data.size()
		data.resize(start + frames * 2)
		var phase := 0.0
		for i in frames:
			var t := float(i) / rate
			var f := lerpf(f0, f1, t / dur)
			phase += TAU * f / rate
			var s := sin(phase)
			if wave == 1:
				s = signf(s) * 0.6
			var env := 1.0 - t / dur if apply_envelope else 1.0
			var v := int(clampf(s * vol * env, -1.0, 1.0) * 32767.0)
			data.encode_s16(start + i * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream
