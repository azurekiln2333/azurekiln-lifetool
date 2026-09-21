# Implementation Plan

1. Fix the media preview route and system-bar configuration; add preview transition and immersive-layout widget coverage.
2. Make instructions a first-class text-plus-image section for food and medicine; add detail-page rendering and backup regression coverage.
3. Remove the duplicate settings heading and reorganize settings into functional child pages.
4. Extend `LifeItem` with lifecycle, location, tagging, value and attachment metadata while preserving old JSON defaults.
5. Add a shared local-data projection for search, filters, favorites, archive state, due reminders and statistics.
6. Expand the editor and item list with the new fields, tags, locations, attachment roles and sort/filter controls.
7. Add the reminders page, statistics page, and meaningful overview sections driven only by repository data.
8. Update ZIP manifest/import/export for the new fields and typed resources; defer deleted-resource cleanup until save.
9. Complete Simplified Chinese and English localization for every new route and state.
10. Run `flutter analyze`, `flutter test`, `git diff --check`, and the DevEco `assembleHap` build; inspect the remaining warnings separately from errors.

## Risky Areas

- `LifeItem.fromJson/toJson`: migration and backup compatibility.
- `HomePage` shell: navigation and derived-state consistency.
- `ItemEditorPage`: attachment lifecycle and cancellation behavior.
- `ItemDetailPage`/`MediaPreviewPage`: nested gesture and system-bar behavior.
- OHOS `EntryAbility` and picker plugin: preserve manual plugin registration and do not edit generated registrant output.
