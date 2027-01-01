# تست‌های Last Signal (فورک admine423dedsjkv)

## اجرا (Godot 4.7.2)

```bash
# ۱) یک‌بار پس از کلون تازه: ایمپورت دارایی‌ها (پوشهٔ .godot/imported در گیت نیست)
godot --path . --import

# ۲) هر سوئیت یک runner مستقل است و کد خروج خودش را دارد (0 = پاس، 1 = شکست)
godot --path . --script res://scripts/tests/test_project_integrity.gd
godot --path . --script res://scripts/tests/test_level_current.gd

# ۳) یا همه با هم (۱۷ سوئیت)
bash scripts/tests/run_all_tests.sh
```

بدون step 1 همهٔ اسپرایت‌ها/فونت‌ها لود نمی‌شوند و تست‌ها شکست می‌خورند (این نویز محیط است، نه باگ).
سوئیت‌ها صحنهٔ واقعی می‌سازند، پس زیر Xvfb (`DISPLAY=:99`) یا سشن دسکتاپ اجرا شوند، نه با `--headless`.

## وضعیت پس از بازنویسی/بازنشستگی (۲۲ دسامبر ۲۰۲۶)

| فایل | پوشش | نتیجهٔ واقعی |
|---|---|---|
| `scripts/tests/test_project_integrity.gd` | قوانین ساختاری مخزن (۷ اتاق، کلون‌ها، قرارداد interactable/door/tower، فونت فارسی، صحنه‌ها) | **103 passed, 0 failed** (exit 0) |
| `scripts/tests/test_core_systems.gd` | منطق ۱۱ ماژول: game_state، mission، combat_brain، combat_system، radar_pulse، lab_puzzles، medbay_puzzles، ship_map_data، lab_block_data، medbay_clinic_data، برابری کلون‌های اتاق | **4341 passed, 0 failed** (exit 0) |
| `scripts/tests/test_level_current.gd` | ۱۷ بازنویسی: سطح فعلی (`main.tscn` → `level_01.tscn`)، بازیکن استک‌دار `level_01_reassembled.tscn`، اتاق‌های مستقل | **211 passed, 0 failed** (exit 0) |
| `scripts/tests/test_runner.gd` | ۵۵ تستی که هنوز بازی واقعی را توصیف می‌کنند (منو، HUD، پازل‌های باقی‌مانده، صدا، باطری) | **55 tests, 0 failed** (exit 0) — پیش از این ۸۹ شکست داشت |
| `scripts/tests/retired/test_retired_manifest.gd` | نگهبان بازنشستگی: ۴۵ تست بازنشسته مستند و آرشیو شده‌اند و به سوئیت‌های فعال برنگشته‌اند | exit 0 |

بقیهٔ سوئیت‌های پروژه (اتاق‌ها، پازل‌ها، پزشکی، گشت، ربات راهنما، اسپرایت‌ها) هم سبزند: `test_orion_rooms`, `test_rooms_lab`, `test_rooms_medbay`, `test_lab_block`, `test_lab_puzzles`, `test_medbay_clinic`, `test_medbay_missions`, `verify_medbay_missions`, `test_guide_rooms`, `test_combat`, `test_anim_multidir`, `test_sprites`.

## تست‌های قدیمی: ۱۱۷ → ۵۵ + ۱۷ + ۴۵

سوئیت قدیمی برای سطح «Orion» پیش از معماری اتاق‌محور نوشته شده بود (کنسول‌ها، برج‌ها، پازل بریکر/سیم/فیوز، کش‌های مخفی، گشت `SecurityRobot`/`ScannerRobot`، ماشین حالت `Level01Enemy`، ناوبری اطراف کرت). با معماری فعلی همان ۸۹ شکست را می‌داد: ۴۷ تست شکست کامل + ۱۵ تست با شکست درونی (۶۲ تست). این شکست‌ها روی `main` بالادست (`a3fe16b0`) هم عیناً وجود داشت، پس درِفت خود پروژه بود، نه رگرسیون فورک.

- **۱۷ تست بازنویسی شد** و در `scripts/tests/test_level_current.gd` با معماری فعلی پوشش دارد.
- **۴۵ تست بازنشسته شد**؛ دلیل هرکدام در `scripts/tests/retired/RETIRED.md` نوشته شده.
- کد اصلی همهٔ آن‌ها در `scripts/tests/retired/test_legacy_level_suite.gd` آرشیو شد (اجرا نمی‌شود؛ فقط سند است).
- **۵۵ تست** باقی‌مانده در `test_runner.gd` دست‌نخورده ماندند و سبزند.
- حذف‌ها نیمه‌کاره نیستند: هم تابع و هم ثبت در لیست اجرا برداشته شد و `test_retired_manifest.gd` اگر تستی از فهرست بازنشسته دوباره در سوئیت فعال ظاهر شود یا از آرشیو گم شود، شکست می‌دهد.

## مسیر تصمیم

اهورا گزینهٔ **الف** (هم‌ترازی با معماری اتاق‌محور) را تأیید کرد و به شکل «بازنویسی هرچه زنده است + بازنشستگی هرچه منسوخ است» اجرا شد. سیم‌کشی `scenes/main.tscn` دست‌نخورده ماند (خارج از دامنهٔ این تغییر) و هیچ فایل `.dmm` هم لمس نشد.

## چیزهایی که تست نشده / تست نمی‌شود
- `scripts/tests/retired/` فقط سند است و در هیچ runnerی اجرا نمی‌شود.
- `addons/godot_ai/` و اسکریپت‌های ابزار (`shot_*.gd`، `bake_floor.gd`، `snapshot_floor.gd`) خارج از دامنه‌اند.
- رفتار ورودی/حرکت بازیکن که فقط در صحنه لودشده معنا دارد، در `test_runner.gd` (۵۵ تست باقی‌مانده) و `test_level_current.gd` پوشش داده شده.
