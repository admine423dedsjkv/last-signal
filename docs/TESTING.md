# تست‌های Last Signal (فورک admine423dedsjkv)

## اجرا (Godot 4.7.2)

```bash
# ۱) یک‌بار پس از کلون تازه: ایمپورت دارایی‌ها (پوشهٔ .godot/imported در گیت نیست)
godot --path . --import

# ۲) هر سوئیت یک runner مستقل است و کد خروج خودش را دارد (0 = پاس، 1 = شکست)
godot --path . --script res://scripts/tests/test_project_integrity.gd
godot --path . --script res://scripts/tests/test_core_systems.gd

# ۳) یا همه با هم
bash scripts/tests/run_all_tests.sh
```

بدون step 1 همهٔ اسپرایت‌ها/فونت‌ها لود نمی‌شوند و تست‌ها شکست می‌خورند (این نویز محیط است، نه باگ).

## سوئیت‌های افزوده‌شده

| فایل | پوشش | نتیجهٔ واقعی |
|---|---|---|
| `scripts/tests/test_project_integrity.gd` | قوانین ساختاری مخزن (۷ اتاق، کلون‌ها، قرارداد interactable/door/tower، فونت فارسی، صحنه‌ها) | **103 passed, 0 failed** (exit 0) |
| `scripts/tests/test_core_systems.gd` | منطق ۱۱ ماژول: game_state، mission، combat_brain، combat_system، radar_pulse، lab_puzzles، medbay_puzzles، ship_map_data، lab_block_data، medbay_clinic_data، برابری کلون‌های اتاق | **4341 passed, 0 failed** (exit 0) |
| `scripts/tests/test_runner.gd` (از خود پروژه) | بازی سرتاسری روی صحنهٔ سطح | **320 passed, 89 failed** (exit 1) — پیش از این تغییرات هم دقیقاً همین بود |

## شکست‌های test_runner.gd از کجاست

هیچ‌کدام از ۸۹ شکست از منطق بازی نیست؛ همه یک ریشه دارند:

- تست‌ها سطح را از `res://scenes/levels/level_01.tscn` می‌سازند.
- آن صحنه سطح **قدیمی** «Orion» است: ۱۴۷۴ اسپرایت کاشی، `Player` = `scenes/characters/player.tscn` (بدون گره `Stack`)، ۰ شیء مخفی، ۱ interactable، ۰ ربات، بدون پراپ پزشکی.
- معماری **جدید** اتاق‌محور است: `scripts/levels/rooms/<room>/` و `scenes/levels/rooms/<room>/` با `player_<room>.tscn` (دارای `Stack`) و سطح بازچینی‌شدهٔ `scenes/levels/level_01_reassembled.tscn` (دنیای ۳۸۴۰×۲۱۶۰).
- `scenes/main.tscn` هم به همان `level_01.tscn` قدیمی وصل است (طبق مستند بازچینی، قرار بود صحنهٔ بازچینی جای آن بنشیند).

نتیجه‌گیری: **درِفت در سیم‌کشی صحنهٔ سطح است، نه باگ منطقی.** نسخهٔ موتور هم مقصر نیست (همان ۸۹ شکست روی 4.8 و روی 4.7.2 یکسان بود؛ پروژه 4.7.2 می‌خواهد). `compute_target_velocity` وجود دارد (`scripts/characters/player.gd:643`).

## تصمیم لازم (بدون تأیید اهورا اعمال نشد)

- **الف)** `main.tscn` را به `level_01_reassembled.tscn` وصل کن و ۶۶ ارجاع تست را به آن تغییر بده (فایل قدیمی حذف نمی‌شود).
- **ب)** تست‌ها را با سطح قدیمی هم‌تراز کن (پوشش کم می‌شود).

هر دو مسیر سیم‌کشی سطح بازی را عوض می‌کند، پس در این تغییر اعمال نشد.

## چیزهایی که تست نشده / تست نمی‌شود
- `addons/godot_ai/` و اسکریپت‌های ابزار (`shot_*.gd`، `bake_floor.gd`) خارج از دامنه‌اند.
- رفتار ورودی/حرکت بازیکن که فقط در صحنه لودشده معنا دارد، همان‌جا در `test_runner.gd` پوشش داده شده.
