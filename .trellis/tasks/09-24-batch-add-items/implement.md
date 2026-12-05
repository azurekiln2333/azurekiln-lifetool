# Implementation Plan

1. Add localized labels for batch add, selected image count, batch save feedback/errors, and unnamed items.
2. Add the batch page using `ImagePickerService` and `ImageAssetStore`; validate empty selection, per-image IDs, per-item primary image paths, and cleanup on partial image-write failure.
3. Add a create-only action to `ItemEditorPage`; return a typed batch result through the existing navigation flow.
4. Update `HomePage` to accept single-item or batch results and save the resulting list through the existing repository/workspace path. Keep selected-image order stable in the displayed list.
5. Allow blank names to round-trip through `LifeItem.fromJson`; keep ordinary new-item name validation and allow partial edits for existing blank-name batch records.
6. Render the localized unnamed fallback in item cards, reminder rows, archive rows, and item detail titles.
7. Format touched Dart files, run `flutter analyze`, inspect the resulting diff and `git diff --check`. Do not add or run tests unless requested.

## Review Points

- Batch records are not inserted before every image resource has been staged successfully.
- A failed image write cleans up only files written by the current attempt.
- HomePage remains the sole persistence owner; pre-existing user edits in `home_page.dart` and `app_localizations.dart` are preserved.
- Normal single-item creation still requires a name.
