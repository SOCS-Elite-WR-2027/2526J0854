# Stocka — Implementation Plan

## Goal

Restated from the brief: communities need practical guidance to handle supply inventory before and during an incident. Stocka organizes essential safety information and response steps so users can act more confidently. Done means the user can maintain organized supply inventory records, update those records over time, and retrieve a clear summary of current status.

App name: Stocka. Proposed package id: `com.example.stocka`. Working folder: `Source-Code/`.

## Screens and bottom navigation

| Screen | Purpose |
|---|---|
| Dashboard | Summary of current status: total items, low-stock count, expired/expiring count, recent updates, quick actions |
| Inventory | Searchable, filterable list of all supply records with status chips |
| Supply editor | Add or edit a record: name, category, quantity, unit, threshold, location, expiry, notes |
| Supply detail | Full record, quick quantity/status update, delete |
| Response guide | Practical before/during incident steps and a checklist tied to supply categories |
| Settings | Theme mode (system/light/dark), reset sample data, about |

Bottom navigation (4 items): **Home**, **Inventory**, **Response**, **Settings**. Editor and detail are pushed routes from Inventory/Dashboard.

## Data model and local persistence (offline-first)

`SupplyItem`: `id`, `name`, `category`, `quantity`, `unit`, `lowStockThreshold`, `location`, `expiryDate` (nullable), `notes`, `updatedAt`.

`SupplyStatus`: enum derived from quantity vs threshold and expiry (`ok`, `low`, `expiring`, `expired`).

`InventoryRepository`: single source of truth holding a `ValueNotifier<List<SupplyItem>>`. Loads on startup from `shared_preferences` as a JSON array; every add/edit/delete/quantity update writes the whole list back immediately. No network, no login. Seeded sample records on first run so the dashboard is useful immediately. A `reset()` restores the seed. A repository abstraction keeps persistence replaceable if a database is needed later; tests use an in-memory implementation.

## Theme and folder structure

Material 3, light + dark, system mode by default. Teal/green seed color with semantic status colors (ok/low/expiring/expired). Responsive single-column layout with max-width content on wide screens.

```
lib/
  main.dart
  app.dart
  theme/app_theme.dart
  models/supply_item.dart
  models/supply_status.dart
  data/inventory_repository.dart
  data/inventory_store.dart
  data/seed_inventory.dart
  screens/dashboard_screen.dart
  screens/inventory_screen.dart
  screens/supply_editor_screen.dart
  screens/supply_detail_screen.dart
  screens/response_screen.dart
  screens/settings_screen.dart
  widgets/summary_card.dart
  widgets/supply_tile.dart
  widgets/status_chip.dart
  widgets/empty_state.dart
  widgets/checklist_row.dart
test/
  models/supply_item_test.dart
  data/inventory_repository_test.dart
```

Dependencies: Flutter SDK only plus `shared_preferences`. If `flutter pub get` cannot fetch that package, fall back to a repository with in-memory persistence for the web preview and record the limitation in the changelog rather than faking it.

## Milestones

| Milestone | Delivers | Screenshot | Verification |
|---|---|---|---|
| M1 | `flutter create` scaffold, Material 3 light/dark theme, bottom nav shell, dashboard placeholder | `assets/screenshots/01-dashboard-shell.png` | `flutter analyze`, `flutter test` |
| M2 | Model, status derivation, repository + local storage + seed data; dashboard shows real summary | `assets/screenshots/02-dashboard-status.png` | `flutter analyze`, `flutter test` |
| M3 | Inventory list, search, category/status filter, empty state | `assets/screenshots/03-inventory-list.png` | `flutter analyze`, `flutter test` |
| M4 | Add/edit form with validation and persistence | `assets/screenshots/04-supply-editor.png` | `flutter analyze`, `flutter test` |
| M5 | Detail screen, quick quantity update, delete | `assets/screenshots/05-supply-detail.png` | `flutter analyze`, `flutter test` |
| M6 | Response guide checklist, settings/theme toggle/reset, polish | `assets/screenshots/06-response-guide.png` | `flutter analyze`, `flutter test` |

One commit-ready increment per milestone; each uses the two-commit checkpoint workflow (change + `docs(changelog)`), and each screenshot is referenced in its changelog entry. Screenshots are captured from Chrome at `flutter run -d chrome --web-port=8080` with the window focused and maximized.

## Risks / open questions

- `Template:` in the brief is still a placeholder; this repo is being treated as the template. Confirm the intended template path/URL.
- `origin` currently points to `Common-Template.git`; confirm the push target before any push. Never invent a remote URL.
- Python and `adb` are missing; neither is required for `flutter analyze`, `flutter test`, or the Chrome preview.
- `opencode` is blocked by PowerShell execution policy; run it with `ExecutionPolicy Bypass` if the commit command needs the CLI.
- Android release builds may need `android/local.properties`; it must never be committed.
- Chrome must be the only visible window during capture; otherwise the screenshot is invalid, not reused.
