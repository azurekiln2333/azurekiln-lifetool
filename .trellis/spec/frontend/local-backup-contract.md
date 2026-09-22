# Local Resource and Backup Contract

## 1. Scope / Trigger

This contract applies to the local-first item repository, image resources,
complete backup archives, and the OHOS picker bridge. It is required because a
single user action crosses Flutter UI, Dart services, application storage, and
the native OHOS MethodChannel.

## 2. Signatures

- `ImageAssetStore.saveBytes({itemId, bytes, originalName, role}) -> Future<String>`
- `ImageAssetStore.readBytes(relativePath) -> Future<Uint8List?>`
- `ItemTransferService.encodeArchive(items) -> Future<Uint8List>`
- `ItemTransferService.decodeArchive(bytes) -> ImportedBackup`
- `ImagePickerService.pickImages() -> Future<List<PickedImage>>`
- `ImagePickerService.pickBackup() -> Future<PickedDocument?>`
- `ImagePickerService.saveBackup(bytes, fileName) -> Future<bool>`
- OHOS channel: `pickImages`, `pickBackup`, and `saveBackup`

## 3. Contracts

- Application resources live below the app support directory in `lifetool/`.
- Image files live below `lifetool/images/` and are referenced as relative
  paths such as `images/<generated-name>.jpg`.
- Backup archives contain `backup.json`, `manifest.json`, and zero or more
  `images/<file>` entries. `backup.json` stores item metadata and relative
  resource paths.
- The OHOS image operation uses `PhotoViewPicker`; backup import/export uses
  `DocumentViewPicker`.
- All picker byte payloads are `Uint8List`/`Uint8Array` values. Picker
  cancellation returns an empty result or `null`, not an error message.

## 4. Validation & Error Matrix

| Condition | Required behavior |
| --- | --- |
| Absolute or traversal resource path | Reject or ignore the path; never access it |
| Missing `backup.json` or unsupported format | Throw `FormatException` |
| Resource listed in metadata but absent from archive | Keep the item and omit only the missing resource |
| Duplicate item ID in one archive | Reject the archive |
| Picker cancellation | Return no selection and preserve current data |
| Picker/storage read failure | Surface a localized operation error |
| Legacy `imageBase64` without `imagePaths` | Decode and migrate when local storage is available |

## 5. Good / Base / Bad Cases

- Good: export writes a ZIP containing item metadata and every existing image,
  then passes the ZIP bytes to the native Document Picker.
- Base: import of a JSON backup with no resources still restores valid item
  metadata.
- Bad: trusting an archive path such as `images/../items.json`, overwriting an
  unrelated local file, or saving only JSON while reporting a full backup.

## 6. Tests Required

- Archive round trip asserts item fields, primary images, detail images, and
  attachment paths are preserved.
- Archive parsing asserts unsafe paths and duplicate IDs are rejected.
- Legacy JSON/Base64 import asserts migration remains readable.
- UI tests assert category counts use real records and empty units do not add
  extra unit text.
- OHOS build must compile the custom picker plugin; device testing must confirm
  Photo Picker and Document Picker dialogs and URI byte reads.

## 7. Wrong vs Correct

### Wrong

```dart
final json = ItemTransferService.encode(items);
await picker.save(json, 'backup.json');
```

This loses image resources while presenting the action as a complete backup.

### Correct

```dart
final archive = await ItemTransferService.encodeArchive(items);
await ImagePickerService.saveBackup(archive, 'lifetool-backup.zip');
```

The archive is assembled from item metadata and local image bytes before the
native Document Picker chooses the destination.
