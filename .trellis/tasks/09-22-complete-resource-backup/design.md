# Design

## Boundaries

### Data model

`LifeItem` adds resource-path fields while retaining legacy `imageBase64` reading compatibility:

- `imagePaths`: ordered relative paths under `images/`.
- `detailImagePaths`: map from detail key to ordered relative paths; `instructions` is the first supported key.
- legacy `imageBase64` is read only as a migration source and is not emitted for newly saved records.

All paths are relative to the app data root. The resource service rejects absolute paths and path traversal during import.

### Resource storage

Create a conditional `ImageAssetStore` implementation:

- IO platforms: `getApplicationSupportDirectory()/lifetool/images/`.
- Web/stub platforms: preserve in-memory or legacy data behavior without importing `dart:io` into web builds.
- Resource names: `<item-id>-<timestamp>-<sequence>.<extension>`; detail resources use `<item-id>-instructions-...`.
- Store returns file metadata (bytes and display name) for UI and supports copy, delete, read, and export lookup.

### Transfer format

Use the existing `archive` package to create a ZIP in memory, then write it through the platform file export service:

```text
lifetool-backup-YYYYMMDD-HHmmss.zip
  backup.json
  images/<relative resource files>
  manifest.json
```

`backup.json` stores the versioned item list and relative paths. `manifest.json` stores format/version/export time and resource checksums/sizes. Import validates paths, extracts only supported files, renames collisions, rewrites imported item paths to the local resource names, and then merges items by stable item ID.

### Platform file picker contract

Extend the existing OHOS MethodChannel plugin with typed operations:

- `pickImages`: `PhotoViewPicker`, image MIME type, multiple selection, returns URI/name/bytes records.
- `pickBackup`: `DocumentViewPicker.select` filtered to ZIP/JSON, returns file bytes/name.
- `saveBackup`: `DocumentViewPicker.save`, writes ZIP bytes to the returned document URI.

The Dart service uses these operations on OHOS and keeps `file_picker` for other platforms. The Flutter method channel payload uses `Uint8Array`/Dart `Uint8List`, not `ArrayBuffer`.

### UI structure

- `HomePage` remains the shell with three navigation destinations: overview, items, settings.
- Remove the AppBar popup menu and route import/export through a dedicated `SettingsPage` and child pages.
- Add `MediaPreviewPage`/dialog for full-screen `InteractiveViewer` plus `PageView`.
- Add a reusable `ResourceCarousel` for editor, detail, and instruction images.
- `ItemEditorPage` owns selection and ordering state, saves bytes through `ImageAssetStore`, and shows image file sizes.
- `ItemDetailPage` shows all resource carousels and instruction image attachments.
- Settings subpages: data and backup, media/storage, language, help/about.

### Localization

Replace the single Chinese-only localization implementation with a locale-aware implementation supporting `zh_CN` and `en_US`. `LifeToolApp` receives a persisted locale and exposes a callback for language changes. All newly added labels, picker errors, file-size labels, settings titles, and empty states use localization getters or parameterized methods.

## Migration and Failure Handling

- On load, legacy Base64 images are decoded and copied to the resource directory with a deterministic unique name; saving the migrated item clears the Base64 field.
- Missing resources render a localized placeholder and do not prevent other items from loading.
- ZIP import is transactional at the application level: validate and extract to a temporary import directory first, then move resources and save item metadata; failed imports leave the existing list unchanged.
- Picker cancellation returns without a snackbar; malformed archives, unsupported paths, and IO failures show localized errors.

## Verification Strategy

- Unit tests for model round trips, legacy migration, relative path validation, archive export/import, collision renaming, and size formatting.
- Widget tests for settings navigation, removal of the AppBar popup, multi-image editor state, category counts, omitted empty units, and locale switching.
- `flutter analyze`, `flutter test`, and the DevEco `assembleHap` command.
- Device verification remains required for actual OHOS Photo Picker and Document Picker dialogs.
