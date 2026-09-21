# Technical Design: Item Management and Life Categories

## Boundary

The feature is implemented as a local-first Flutter module under `lib/`. It provides one reusable item model and category-specific optional fields for clothing, food, housing, and travel. It does not add accounts, a server, cloud synchronization, OCR, or medical advice.

## Architecture

```text
Flutter UI
  -> ItemRepository (local JSON persistence)
  -> SharedPreferences

Import/Export service
  -> JSON backup with inline base64 image data
  -> FilePicker file selection and save/download
```

- `LifeItem` owns the stable data contract and JSON serialization.
- `ItemRepository` owns persistence and keeps UI independent from the storage package.
- `ItemTransferService` validates the backup envelope before changing repository data.
- UI pages are split into overview, editor, and detail surfaces. The editor uses one form and renders category fields from the selected category.
- Chinese UI strings are centralized in an app-localization class. The first release exposes `zh_CN` and keeps the delegate extensible for later locales.

## Data Contract

Each item contains:

- identity and audit fields: `id`, `createdAt`, `updatedAt`;
- common fields: `name`, `category`, `quantity`, `unit`, `brand`, `purchasePlace`, `purchaseDate`, `notes`;
- optional image payload as base64-encoded bytes plus MIME type;
- category-specific `details` as a string map so empty optional fields are omitted from the form payload and older backups remain readable.

The export envelope contains a format version, export timestamp, and an array of serialized items. Import accepts only a known version and validates each item before presenting the import count.

## Import Semantics

Import is additive and stable-ID aware:

- new IDs are appended;
- an existing ID updates the existing item rather than creating a duplicate;
- malformed files are rejected before repository writes;
- an import is written as one replacement snapshot only after the full file validates.

This keeps repeated restores predictable and prevents a failed import from clearing existing data.

## Platform Notes

- `file_picker` supplies bytes for image selection and JSON backup selection.
- Export uses the package's save/download path where available; the UI reports platform errors instead of silently claiming success.
- `shared_preferences` stores the JSON snapshot and keeps the first version offline and portable across supported Flutter targets.
- Inline base64 images are intentionally scoped to personal item photos and MVP-sized datasets. A future large-library version can migrate images to app files with references.

## UX

- The home screen is a Material 3 dashboard with four category cards, search, filter chips, and item cards.
- A clear add action opens the editor. Import and export live in the app bar menu.
- The editor keeps entered values when image selection is cancelled or fails.
- The detail page shows all common and category-specific fields, image, edit, and delete actions.
- Delete requires confirmation. Save, import, export, empty, loading, and error states are localized in Chinese.

## Compatibility and Rollback

Existing default counter behavior is replaced because the repository contains no product data or public app API. The first persisted key is namespaced (`lifetool.items.v1`); future migrations can add a new key/version without changing the backup contract.
