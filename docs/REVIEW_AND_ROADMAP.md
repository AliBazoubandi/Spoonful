# Spoonful (`قاشق سرپر`) — Master Code Review & Feature Roadmap

**Baseline:** 2026-12-19 · Flutter 3.47.0 / Dart 3.13.0 · Android + Windows · `lib/` 13,580 LOC (excl. `.g.dart`), `test/` 2,000 LOC.
**Verified checks at baseline:** `flutter analyze --no-pub` → 0 issues (vanilla `flutter_lints` only); `flutter test --no-pub` → **72/72 pass**; seed DB (`assets/seed/foods.json`) → **74 foods, 0 duplicates, 0 `perUnit` entries**.

> This document merges two independent code reviews and feature plans into a single source of truth, with verified corrections (e.g. `toggleHidden` is used in `custom_foods_screen.dart:260` for custom foods, only missing for seed foods; `F-05` numbering gap closed).

---

## Executive Verdict

Spoonful is a **well-structured, warm, Persian-first v0.9** with real strengths: honest layered architecture (`presentation → state → domain ← data`), snapshotted `meal_items` history, SQLite foreign keys with `PRAGMA foreign_keys = ON`, undo support for deletes, thoughtful Persian/Jalali utilities (`PersianDigits`, `PersianSearch`, `JalaliUtils`), and 72 passing baseline tests.

It is **not yet v1.0** because of silent data-correctness bugs, unsafe backup/restore, a fake hardcoded `2000 kcal` goal masking the onboarding state, dead settings/APIs, broken gram-mode logging UX, and shallow tests that missed every bug below.

---

## Part 1: Consolidated Code Review

### P0 — Critical Bugs & Data-Loss Risks

| ID | Issue | Where | Fix Strategy |
| --- | --- | --- | --- |
| **P0-1** | **Custom `perUnit` foods always log `0 kcal` / `0` macros** | `nutrition_calculator.dart`, `custom_food_editor_screen.dart`, `food_log_sheet.dart`, `food_search_screen.dart` | Treat `food.kcalPer100g/...` as per-default-unit fallback when `basis == perUnit` and no unit override exists; also render `computed.warning` in `FoodLogSheet`; show unit calories in `FoodSearchScreen`; add regression tests. |
| **P0-2** | **Backup copies live DB; restore lacks validation/sidecar cleanup & skips provider invalidation** | `backup_restore_service.dart`, `backup_restore_dialog.dart`, `open_connection.dart` | Export via `VACUUM INTO ?` to temp file. Validate restore candidate in temp DB (`SQLite magic`, size, `PRAGMA integrity_check`, `user_version == schemaVersion`, required tables). Delete `-wal`/`-shm`/`-journal` sidecars. Move DB from `Documents` (OneDrive-synced on Windows) to `getApplicationSupportDirectory()` with one-time migration. Invalidate **all** dependent providers (or rebuild DB cleanly without requiring restart). |
| **P0-3** | **Fresh install silently assigns fake `2000 kcal` goal** | `settings_repository.dart`, `settings_providers.dart`, `goals_summary_card.dart`, `history_providers.dart`, `ai_export_dialog.dart` | Stop returning fake `2000/120/200/65` when no DB row exists or goals are null. Keep defaults strictly in a separate `GoalDefaults` constant for calculators/presets. Make `GoalsSummaryCard._buildNoGoalsCard` genuinely reachable on fresh installs. |
| **P0-4** | **No Git repository** *(fixed in this branch)* | repo root | Initialize `git` with logical layered commits, `.gitignore` protecting keystores, and GitHub Actions CI. |

### P1 — High-Impact Functional, State & UX Bugs

| ID | Issue | Where |
| --- | --- | --- |
| **P1-1** | **Stale global search filters & spinner flash per keystroke** — `foodSearchQueryProvider`/`foodCategoryFilterProvider`/`foodFavoritesOnlyProvider` aren't `autoDispose`; `_searchController` starts empty; loading replaces list with full-screen spinner; full-table scan runs on every keystroke with no debounce. | `food_providers.dart`, `food_search_screen.dart`, `food_repository.dart` |
| **P1-2** | **`FoodLogSheet` gram-mode UX & stale quantity submit** — `±0.5/±1` steppers and `0.5–3` presets are unusable for grams; clearing or typing `0` leaves `_quantity` stuck at previous value and keeps Submit enabled; `"ثبت و افزودن بعدی"` pops the sheet despite comment saying reset/keep open. | `food_log_sheet.dart` |
| **P1-3** | **`_selectedUnitType` mutated inside `build()`** without `setState` when a unit is missing. | `food_log_sheet.dart` |
| **P1-4** | **Adding food from Search without `mealId` logs to *today*** instead of `selectedDateProvider`. | `food_search_screen.dart` |
| **P1-5** | **`WeightScreen` Goal Weight card opens `GoalsEditorDialog`** (which has no `goalWeightKg` field; it lives in `ProfileEditorDialog`). | `weight_screen.dart` |
| **P1-6** | **Overflows & contrast bugs** — `MealCard` title overflows header; `WeightScreen` `item.note` overflows `Row`; `weight_screen.dart` & `add_weight_sheet.dart` render `primaryLight` icon on `primaryContainerLight` (~1.1:1 invisible); incomplete `ColorScheme` falls back to Material lavender-grey; `stats.count` badge shows filtered count above all-time list. | `meal_card.dart`, `weight_screen.dart`, `add_weight_sheet.dart`, `app_theme.dart` |
| **P1-7** | **`WeightChartCard` distorts trends** — plots array index instead of actual elapsed days and hardcodes `horizontalInterval: 1.0`. | `weight_chart_card.dart` |
| **P1-8** | **Uniqueness & race conditions** — concurrent `SettingsRepository.getSettings()` calls collide on `id = 1`; `weight_entries.date` lacks `UNIQUE` constraint while `upsertWeightEntry` calls `getSingleOrNull()`; `createMeal` uses `existingMeals.length` for `sortOrder` (collides after delete). | `settings_repository.dart`, `weight_entries_table.dart`, `weight_repository.dart`, `meal_repository.dart` |
| **P1-9** | **`QuickAddDialog` allows `0` & negatives on button state** — button checks `== null` while `_submit` silently returns on `<= 0`. | `quick_add_dialog.dart` |
| **P1-10** | **`DayDetailCard` vs `DayGoalStatus` mismatch** — calendar dot uses `+5%` tolerance (`totalKcal <= goal * 1.05`), detail card uses strict `diffKcal >= 0`. | `day_detail_card.dart`, `history_models.dart` |
| **P1-11** | **Off-by-one period filters & hardcoded `'2020-01-01'`** — `subtract(Duration(days: 7))` inclusive returns 8 days (30 returns 31); AI export hardcodes `'2020-01-01'` for all-time and constructs preview `Future` inside `build()`. | `weight_repository.dart`, `csv_export_service.dart`, `ai_export_dialog.dart` |
| **P1-12** | **`CustomFoodEditorScreen` resource & unit bugs** — `gramsController` never disposed; duplicate unit types allowed; editing a food copies default unit into `_additionalUnits`. | `custom_food_editor_screen.dart` |
| **P1-13** | **Seed loading coupled to screen providers** — only runs when `foodsListProvider`/`customFoodsListProvider` are watched; no `seedVersion` for future additive updates. | `seed_loader.dart`, `food_providers.dart`, `main.dart` |
| **P1-14** | **Unsafe route cast** — `state.extra as FoodWithUnits?` crashes on unexpected extra. | `app_router.dart` |
| **P1-15** | **CSV formula injection & fabricated historical goal diff** — fields starting with `=`, `+`, `-`, `@` aren't neutralized; `daily_summary.csv` writes today's goal on every historical date. | `csv_export_service.dart` |

### P2 — Dead Code, Performance, Architecture & Hygiene

- **Dead / disconnected features:** `defaultSpoonKind` is persisted in Settings and never read anywhere; `daily_macro_bar.dart` has 0 refs; `MascotCompanionCard.onAddMeal` is unused; `MealRepository.reorderMeals()`, `moveMealItem()`, `WeightRepository.getLatestWeight()`, `MealTitleHistoryEntity` have no callers (note: `toggleHidden` *is* wired on `custom_foods_screen.dart`, only missing on seed foods).
- **Performance:** `HamsterMascot` loops `repeat(reverse: true)` forever (permanent 60 fps repaint) and checks `Platform.environment['FLUTTER_TEST']`; `AppTheme.lightTheme`/`darkTheme` are getters instead of `static final`.
- **Duplication & state:** `ThemeModeNotifier` opens a duplicate `StreamSubscription` to `watchSettings()`; 15 redundant `Directionality(textDirection: TextDirection.rtl)` wrappers; hardcoded `2000.0` scattered across 7 files; `FoodRepository` & `MealRepository` duplicate mappers/queries; `_recordTitleHistory` runs outside transaction; `GoalsEditorDialog` overwrites macros with `null`/unvalidated values; `AddMealSheet` hides time on edit; `MascotCompanionCard` duplicates `_encouragingTips` and repeats coaching banner right below `GoalsSummaryCard`.
- **Hardcoded strings & colors:** Hundreds of Persian literals bypass `AppStrings` (249 single-quoted literals in `lib/presentation`); `FoodLogSheet` hardcodes `Color(0xFF4A90E2)` instead of `AppColors.protein`; inline `Colors.redAccent/orange/green/teal/blue`.
- **Data/domain model:** Persisted Dart enum `.name` values with silent fallbacks; no Drift `onCreate`/`onUpgrade` migration strategy yet; `foods.json` puts `"//note"` inside the first food object; `verified: true` on `72/74` approximate foods; `JalaliUtils.formatRelativeDate` mixes `inDays` with `isSameDay`.
- **Assets, tooling & release:** 11 unused font files in `assets/fonts/` (~1.04 MB) + missing `Mikhak-Black.ttf` for `w900`; default tiny Flutter `ic_launcher` icons; `android/app/build.gradle.kts` uses `com.spoonful.app.spoonful`, debug signing for release, and `TODO` comments; hardcoded `«نسخه ۱٫۰»` in Settings; boilerplate `README.md`; vanilla `analysis_options.yaml`; `android/build/reports/problems/problems-report.html` committed accidentally; `widget_test.dart` & `full_app_flow_test.dart` don't override `databaseProvider`.

---

## Part 2: Consolidated Feature Roadmap

**North-star thesis:** Spoonful wins by being **Iranian-food native, Persian-first, offline-first, fast with one hand, and kind (non-shaming)** — plus great AI export.

**Target metrics:** ≥ 4.0 tracked days/week, < 20s median time to log one food, 100% backup/restore reliability.

### v1.0.0 — "Trustworthy" *(current focus: bug fixes + safety)*
- All P0 & P1 fixes from Part 1 (this pass).
- Logical Git history + CI (`flutter analyze` + `flutter test`).
- Real regression tests covering `perUnit` custom foods, `FoodLogSheet`, `BackupRestoreService`, `QuickAddDialog`, `WeightScreen`/`WeightChartCard`, `MealCard` overflow, `SettingsRepository` null goals, and `widget_test` DB isolation.
- Clean `README.md`, strict lints, unused asset cleanup, release-signing scaffold.

### v1.0.x / v1.1.0 — "Onboarding & Fast Logging" *(implemented in v1.2.0)*
- [x] **F-01 · Guided BMR/TDEE Onboarding:** Use the already-collected `userAge`, `userSex`, `userHeightCm`, `goalWeightKg` + activity level + rate (Mifflin-St Jeor, safe floors) to compute real initial goals when `hasGoals == false`.
- [x] **F-02 · Data Safety v2:** JSON export/import with schema version header, weekly rotating auto-backup (keep last 4). *(Optional passphrase AES-GCM encryption deferred.)*
- [x] **F-03 · Templates, Repeat Yesterday & Recipes:** One-tap "repeat yesterday" and saved named meal templates.
- [x] **F-04 · Recent & Frequent Foods + Multi-token Search:** Rank by usage (`food_usage`), indexed normalized column (`nameFaNorm`), multi-token AND queries (`"برنج مرغ"`), and `defaultSpoonKind` wired.
- [x] **F-05 · Multi-Add Tray:** Pick multiple foods in a meal session with last-used quantity/unit and commit in one transaction.
- [x] **F-06 · Complete Existing Meal Actions:** Edit meal time, drag-to-reorder (`reorderMeals`), move item between meals (`moveMealItem`).
- [x] **F-07 · Seed Food Overrides & Hide UI for Seed Foods:** Edit a seed food's nutrition for yourself («نسخه من»), hide/unhide seed foods in Search.
- [x] **F-08 · Seed DB v2 (Versioned & Sourced):** Stable `seedKey` + `seedVersion` for additive updates; grown 74 → 120 Iranian/restaurant/drink/per-unit items with named sources.

### v1.2.0 — "Insight & Habit" *(implemented in v1.2.0)*
- [x] **F-09 · Weekly & Trend Insights Card:** 7-day calorie bars vs goal, protein target hit rate, macro % split, gentle adherence streak, 7-day EMA weight trend overlaid.
- [x] **F-10 · Hydration (Water) Tracker & Body Measurements:** Lightweight water counter on Today + waist/hip/chest/arm tracking alongside weight.
- [x] **F-11 · Local Reminders Preferences (Opt-in):** Non-shaming reminder toggle and default times stored in Settings. *(Android OS scheduled push delivery requires native notification plugin setup.)*
- [x] **F-12 · Offline Persian NL Quick-Add Parser:** Rule-based offline parsing (e.g. `«۲ قاشق برنج و ۱۰۰ گرم مرغ»`) using `PersianDigits` + `PersianSearch`.
- [x] **F-13 · Barcode Lookup (Local Cache):** Offline barcode-to-food mapping table & lookup dialog. *(Camera scanning & opt-in Open Food Facts lookup deferred.)*

### v2.0.0 — "Platform Polish & Reach"
- **F-14 · True Desktop Windows Layout:** `NavigationRail` + two-pane Today view (summary/search alongside meals) replacing the centered 600px phone strip.
- **F-15 · AI Coach Loop & Smart Paste Import:** Trend-enriched AI prompt, one-tap import of LLM-returned meal plans/custom foods, optional BYO-key chat (strictly opt-in, off by default).
- **F-16 · Bilingual (`fa`/`en`) via ARB `AppLocalizations`:** Live RTL/LTR direction switching.
- **F-17 · PDF Weekly Report, Fast Timer & Multi-Profile Support.**
- **Brand Assets:** Custom launcher icon (hamster/spoon motif), splash screen, real `applicationId`.

### Explicitly NOT Building
- Cloud accounts / sync before an E2EE design and real user base.
- Social feeds, leaderboards, or guilt-tripping streak-break notifications.
- Ads or selling diary data.
- An LLM required inside the offline logging path.
