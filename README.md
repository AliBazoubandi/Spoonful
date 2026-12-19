# Spoonful (`قاشق سرپر`)

An offline-first, Persian/RTL calorie, macro, and weight tracker built with Flutter for **Android** and **Windows**, centered on Iranian dishes, household spoon units, and the Jalali (Shamsi) calendar.

## Features
- **Today Dashboard:** Daily calorie ring, macro progress bars, meal cards with undo support, and quick-add calories.
- **Iranian Food Bank:** 74+ pre-seeded Iranian dishes with Persian text normalization (`ي`/`ك`/ZWNJ/diacritics), gram/spoon/piece units, favorites, and custom food creation (`per100g` and `perUnit`).
- **History Calendar:** Jalali monthly calendar with adherence indicators and daily breakdowns.
- **Weight Tracking:** Date-scaled trend chart, goal weight progress, period filters, and notes.
- **Exports & Backup:** Markdown prompt export for LLMs, Excel-safe UTF-8 BOM CSV exports (with formula-injection protection), and validated `VACUUM INTO` SQLite backup/restore.

## Tech Stack
- **UI:** Flutter (Material 3, RTL `fa_IR`, Mikhak font)
- **State & Routing:** `flutter_riverpod`, `go_router`
- **Database:** `drift` + `sqlite3_flutter_libs`
- **Charts & Calendar:** `fl_chart`, `shamsi_date`

## Database Location
The active SQLite database (`spoonful.sqlite`) is stored in the platform **application support directory** (avoiding OneDrive-synced `Documents` on Windows). Existing legacy databases in `Documents` are migrated automatically once on startup.

## Development
```bash
flutter pub get
flutter run -d windows   # or android
flutter analyze
flutter test
```

## Roadmap & Code Review
See [docs/REVIEW_AND_ROADMAP.md](docs/REVIEW_AND_ROADMAP.md) for the consolidated code review and phased feature plan.
