# Implementation Plan

1. Add the archive dependency and define the versioned resource-aware `LifeItem` JSON contract with legacy Base64 compatibility.
2. Implement conditional app-directory resource storage under `lifetool/images/`, including migration, safe relative paths, file metadata, and cleanup.
3. Refactor the image picker service for multi-image results and instruction-image selection.
4. Extend the OHOS plugin with multi-image Photo Picker and Document Picker read/write operations; register them manually in `EntryAbility`.
5. Replace JSON-only transfer with ZIP export/import, including manifest, image resources, transactional extraction, and collision renaming.
6. Rebuild editor and detail media sections for thumbnails, ordering, multi-image carousel, large preview, file sizes, and instruction attachments.
7. Move data operations into settings child pages, remove the AppBar popup, and add storage/media/language/help settings.
8. Add persisted Chinese/English locale switching and remove hardcoded user-visible strings across modified screens.
9. Correct category summaries and optional quantity/unit rendering; preserve empty-state behavior without fake records.
10. Add/adjust unit and widget tests, run Flutter checks, build the signed OHOS HAP, and inspect the final cross-layer data flow.

Validation commands:

```text
flutter analyze
flutter test
<DevEco node> <hvigorw.js> --mode module -p product=default assembleHap --analyze=normal --parallel --incremental --no-daemon
```

Risk points:

- Existing untracked Flutter/OHOS scaffold files must remain untouched unless required by the feature.
- Generated `GeneratedPluginRegistrant.ets` must not be edited; custom picker registration stays in `EntryAbility.ets`.
- ZIP import must never trust archive paths or overwrite unrelated files.
