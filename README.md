# Spoonful (`قاشق سرپر`) — v1.3.1

An offline-first, Persian/RTL calorie, macro, and weight tracker built with Flutter for **Android** and **Windows**, centered on Iranian dishes, household spoon units, and the Jalali (Shamsi) calendar.

## Features (v1.3.1)

### Core Tracking & Speed
- **Today Dashboard:** Animated calorie ring, macro progress bars, meal cards with undo support, quick-add calories, **drag-to-reorder meals**, **move item between meals**, and **one-tap Repeat Yesterday**.
- **Guided BMR / TDEE Calculator (F-01):** 3-step Mifflin-St Jeor onboarding/calculator using age, sex, height, weight, activity level, and goal rate with safe deficit floors.
- **Massive Offline Persian Food Bank (17,450+ pure Persian foods):** Combines **120 curated Iranian dishes** (with real `perUnit` items) and the filtered **Fig Fit Persian Nutrition Database** (**17,331 pure-Persian unique foods, 40,506 serving units, and 1,490 packaged product barcodes** — non-Persian/symbol-only rows excluded), bundled as a compact **436 KB gzipped** seed (`assets/seed/figfit_foods.json.gz`) and batch-inserted via Drift with indexed normalized Persian multi-token search (`nameFaNorm`) and relevance ranking.
- **Smart Logging (F-04, F-05, F-07):** Recent/frequently used foods strip, **multi-add tray** (single transaction), gram-mode & spoon-mode steppers, `defaultSpoonKind` + last-used quantity memory, per-user seed food overrides (`«نسخه من»`), and hide/unhide controls.
- **Meal Templates (F-03):** Save any meal as a reusable template and insert it in one tap from the Add Meal sheet.
- **Offline Persian NL Quick-Add (F-12):** Parse natural phrases like `«۲ قاشق برنج و ۱۰۰ گرم مرغ و ۳ عدد خرما»` completely offline across the entire 17,700+ food database with candidate disambiguation.
- **Offline Barcode Lookup (F-13):** Pre-seeded with **1,544 Iranian product barcodes** mapped directly to food items in the local SQLite database.

### Insights & Wellness
- **7-Day Analysis (`آنالیز ۷ روز گذشته`, F-09):** 7-day calorie bar chart vs goal line, macro calorie % split, protein target hit days, and gentle non-shaming streak.
- **Jalali History Calendar:** Monthly adherence calendar and day breakdown aligned on `+5%` goal tolerance, with RTL-correct navigation arrows.
- **Weight & Measurements (F-10):** Date-scaled trend chart with **7-day EMA moving-average overlay**, goal progress, notes, and **body circumference measurements** (waist, hip, chest, arm).
- **Hydration Tracker (F-10):** Compact daily water glass counter (`250 ml` default, adjustable goal) on the Today screen.
- **Reminder Preferences (F-11):** Opt-in, non-shaming meal reminder times stored in Settings.

### Data Safety & Exports
- **SQLite Backup & Restore:** Consistent `VACUUM INTO` snapshots, deep validation (`integrity_check`, `user_version`, required tables), sidecar cleanup, and full provider invalidation.
- **JSON Export / Import & Weekly Auto-Backup (F-02):** Human-readable versioned JSON backups covering all tables plus automatic weekly rotating snapshots (last 4 kept).
- **AI Prompt & Excel-Safe CSV Exports:** Structured Markdown prompts for LLMs and UTF-8 BOM CSV files with formula-injection protection.

## Tech Stack
- **UI:** Flutter 3.47 (Material 3, RTL `fa_IR`, Mikhak font)
- **State & Routing:** `flutter_riverpod`, `go_router`
- **Database:** `drift` (schema v2 with `onUpgrade` migration) + `sqlite3_flutter_libs`
- **Charts & Calendar:** `fl_chart`, `shamsi_date`

## Database Location
The active SQLite database (`spoonful.sqlite`) is stored in the platform **application support directory** (avoiding OneDrive-synced `Documents` on Windows). Existing legacy databases in `Documents` are migrated automatically once on startup.

## Rebuilding the Fig Fit Seed Asset
To regenerate `assets/seed/figfit_foods.json.gz` from Kaggle's `foods.csv` and `food_units.csv`:
```bash
python scripts/convert_figfit.py <path_to_figfit_csv_dir> assets/seed/figfit_foods.json.gz
```

## Development
```bash
flutter pub get
flutter run -d windows   # or android
flutter analyze
flutter test
```

## Data Attribution & License
Part of Spoonful's food database (17,331 foods, 40,506 units, 1,490 barcodes) comes from the **Food Nutrition Dataset (Fig Fit)** ([amirparsadd/figfit-food-database](https://www.kaggle.com/datasets/amirparsadd/figfit-food-database)) published by [Fig Fit](https://figfit.ir), licensed under **[CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/)** (attribution required, non-commercial, share-alike).

## Roadmap & Code Review
See [docs/REVIEW_AND_ROADMAP.md](docs/REVIEW_AND_ROADMAP.md) for the consolidated code review and roadmap.
