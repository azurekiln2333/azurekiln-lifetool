# Implementation Plan

## Ordered Checklist

1. [x] Add Flutter dependencies for local preferences and cross-platform file selection.
2. [x] Add `LifeCategory` and `LifeItem` with JSON serialization and category field metadata.
3. [x] Add the local repository and JSON import/export service with validation and stable-ID merge semantics.
4. [x] Replace the counter app with a Material 3 localized shell and dashboard.
5. [x] Implement item editor with common fields, dynamic category fields, date pickers, and image import.
6. [x] Implement item detail, edit, delete confirmation, search, category filters, and import/export actions.
7. [x] Add model, repository, and widget interaction tests.
8. [x] Run formatting, analysis, tests, and a production build check where the local Flutter toolchain supports it.

## Validation

- `dart format lib test`
- `flutter analyze`
- `flutter test`
- `flutter build web --no-pub` when the generated web target is available

## Risk Points

- File picker APIs differ across mobile, desktop, and Web; all failures must surface as localized UI feedback.
- Base64 images increase JSON and preferences size; keep this MVP scoped to personal item photos and document the migration boundary.
- Date fields must round-trip as ISO 8601 strings and render in a stable local format.
- Dynamic category fields must not discard common form values when the category changes.

## Commit Boundaries

- Commit 1: task planning artifacts.
- Commit 2: data model, repository, and transfer layer.
- Commit 3: app shell, dashboard, and localization.
- Commit 4: editor, detail, and item actions.
- Commit 5: tests, documentation, and final verification.
