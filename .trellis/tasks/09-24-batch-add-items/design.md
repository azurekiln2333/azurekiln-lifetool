# Technical Design: Batch Add Items

## Boundary

Keep batch creation in the item UI and reuse the current picker, local image store, and workspace persistence. The batch page returns a typed `List<LifeItem>` to the existing add route; it does not write directly to repositories.

## UI Flow

```text
New Item Editor
  -> Batch Add Page
  -> multi-select images + choose category
  -> preview/remove selected images
  -> create one LifeItem per image
  -> return List<LifeItem>
  -> HomePage inserts and persists the complete batch
```

- Show the batch action only while creating a new item.
- Keep normal single-item editing unchanged, including its required name.
- The batch page owns only selected images, category, and saving state.

## Data Contract

- Generate one unique item ID and one timestamp pair per selected image.
- Save that image with `ImageAssetStore.saveBytes(itemId: id, role: 'image')` and put its relative path in the item's `imagePaths`.
- Set the shared category and leave `name` and all user-entered fields empty/defaulted.
- `LifeItem.fromJson` must accept an empty string for `name` while continuing to reject a missing/invalid ID and category.
- Permit saving an empty name only when editing a record that already has an empty name. Use a localized fallback in item list/reminder/detail titles.

## Failure Handling

- Picker cancellation leaves the current selection unchanged.
- Save images sequentially and collect paths. If any save fails, delete paths written by this attempt and keep the page open with its selection intact.
- Do not return records until all selected images have been stored successfully.
- The existing HomePage save path remains the only owner of repository/workspace writes.

## Files

- `lib/screens/item_bulk_add_page.dart`: selection, previews, category, resource staging, and record construction.
- `lib/screens/item_editor_page.dart`: create-only entry point and list result forwarding.
- `lib/screens/home_page.dart`: accept either one item or a batch and persist the batch in one snapshot; display fallback names.
- `lib/models/life_item.dart`: deserialize an empty item name.
- `lib/screens/item_detail_page.dart`: display fallback name in the detail title.
- `lib/screens/reminder_page.dart` and `lib/screens/settings_page.dart`: display fallback names for reminders and archived items.
- `lib/l10n/app_localizations.dart`: batch controls, save feedback/errors, and unnamed-item fallback.

## Compatibility

Existing non-empty names, item IDs, image paths, JSON shape, and complete backup format remain unchanged. Empty names are valid only for the new batch flow and its later edits.
