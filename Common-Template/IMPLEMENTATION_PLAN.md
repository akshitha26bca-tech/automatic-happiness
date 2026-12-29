# Health Record Locker — Implementation Plan

## Goal
Build an offline-first **Health Record Locker** Flutter mobile application (`health_record_locker`, package `com.example.health_record_locker`) that replaces scattered medical files and photos with a searchable, categorized local directory.

- **Working folder**: `Source-Code/`
- **Target platforms**: Android (mobile) and Web (Chrome preview)
- **Persistence**: Local device storage via `shared_preferences` (no login, no cloud sync)

## Screens & Bottom Navigation
Material 3 `NavigationBar` with 3 primary tabs:
1. **Records** (`lib/screens/records_screen.dart`) — Real-time search across titles, categories, notes, doctors/labs, tags, and local file references; category filter chips; sort menu (`Pinned first`, `Newest first`, `Oldest first`, `Title A–Z`); FAB to add a record.
2. **Categories** (`lib/screens/categories_screen.dart`) — Folder-style overview for all 7 health document categories with record counts and latest record dates; opens `CategoryDetailScreen` (`lib/screens/category_detail_screen.dart`).
3. **Locker** (`lib/screens/locker_screen.dart`) — Local directory summary stats, recently updated records, `System` / `Light` / `Dark` theme selector, JSON export/import backup dialogs, restore sample data, and clear all.

Additional screens:
- **Add / Edit Record** (`lib/screens/record_form_screen.dart`) — Validated form for title, category, record date, provider/clinic, local document path reference, notes, comma-separated tags, and pin toggle.
- **Record Details** (`lib/screens/record_detail_screen.dart`) — Full view with copyable file reference, notes, tags, timestamps, pin, edit, and delete confirmation.

## Data Model
Each `HealthRecord` (`lib/models/health_record.dart`) stores:
- `id`, `title`, `category` (`HealthCategory`), `recordDate`
- `provider`, `documentRef` (local file path/folder reference), `notes`, `tags`
- `isPinned`, `createdAt`, `updatedAt`

## Categories (`lib/models/health_category.dart`)
`Lab Report`, `Prescription`, `Imaging`, `Vaccination`, `Discharge Summary`, `Insurance`, `Other`.

## Theme & Folder Structure
Material 3 light and dark themes seeded from teal (`#0F766E`) in `lib/theme/app_theme.dart`.

```text
Source-Code/
├── pubspec.yaml
├── analysis_options.yaml
├── web/
│   ├── index.html
│   └── manifest.json
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── models/        (health_category.dart, health_record.dart)
│   ├── services/      (record_repository.dart)
│   ├── state/         (locker_controller.dart)
│   ├── theme/         (app_theme.dart)
│   ├── utils/         (date_formatter.dart)
│   ├── widgets/       (category_badge.dart, empty_state.dart, record_card.dart, stat_tile.dart)
│   └── screens/       (home_shell.dart, records_screen.dart, categories_screen.dart,
│                       category_detail_screen.dart, locker_screen.dart,
│                       record_detail_screen.dart, record_form_screen.dart)
└── test/
    ├── health_record_model_test.dart
    └── widget_test.dart
```

## Remaining Environment Steps
The Flutter application source code and tests are written in `Source-Code/`. On this machine, `flutter`, `dart`, `adb`, and `java` are currently missing from `PATH`.

Once Flutter (and Android SDK for APK/AAB) is installed:
```powershell
cd Source-Code
flutter create . --platforms=android --org com.example --project-name health_record_locker
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port=8080
flutter build apk --release
flutter build appbundle --release
```
