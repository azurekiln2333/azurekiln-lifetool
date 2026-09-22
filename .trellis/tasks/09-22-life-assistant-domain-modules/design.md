# Design

## Architecture Boundary

Keep `LifeItem` for generic household inventory. Add a versioned
`LifeWorkspace` aggregate for domain records:

```text
LifeWorkspace
  items: List<LifeItem>
  homes: List<HomeRecord>
  vehicles: List<Vehicle>
  plants: List<PlantRecord>
  tasks: List<LifeTask>
```

The workspace repository owns persistence and migration. UI pages receive the
workspace or a typed slice and return updated records; widgets do not parse raw
JSON or derive domain state independently.

## Domain Models

- `HomeRecord`: id, name, kind, room, status, nextMaintenance, cost, notes,
  imagePaths, attachmentPaths, maintenanceEntries.
- `Vehicle`: id, name, make, model, plate, vin, odometer, energyType,
  purchaseDate, insuranceDate, inspectionDate, notes, imagePaths,
  attachmentPaths, fuelEntries, chargeEntries, maintenanceEntries,
  parkingEntries, expenseEntries.
- `PlantRecord`: id, name, species, location, light, wateringIntervalDays,
  lastWatered, fertilizingIntervalDays, lastFertilized, plantedDate,
  harvestDate, healthNotes, imagePaths, careHistory.
- `LifeTask`: id, title, domain, linkedId, dueDate, repeatRule, priority,
  completed, notes, imagePaths, updatedAt.

Child records use typed maps/lists and stable IDs. Dates are stored as ISO-8601
strings and numeric amounts as JSON numbers. Missing fields default safely for
old data.

## Persistence And Backup

Use one local JSON envelope with a version and preserve the current item-only
storage as a migration source:

```json
{
  "format": "lifetool-workspace",
  "version": 1,
  "items": [],
  "homes": [],
  "vehicles": [],
  "plants": [],
  "tasks": []
}
```

The ZIP archive keeps `backup.json` for compatibility, adds `workspace.json`
for the domain aggregate, and stores all referenced files below `images/`.
Import validates relative paths, extracts resources to a temporary directory,
renames collisions, rewrites paths, then commits the merged workspace.

## Navigation

The existing four shell destinations remain: Overview, Items, Reminders, and
Settings. The overview becomes a real assistant dashboard. The assistant contains module entry tiles and actionable
sections:

```text
Overview
  Quick actions: item / home / vehicle / plant / task
  Today: overdue and due tasks
  Vehicle: next service / inspection / cost
  Home: maintenance due / documents
  Garden: plants needing water / fertilizer
Items
Reminders (shared tasks)
Settings
```

Each domain has its own list, empty state, editor, and detail page. Vehicle
detail owns child-page navigation for fuel/charge, maintenance, parking,
expenses, and documents.

## Shared Projections

Create one `LifeAssistantInsights` service for due tasks, vehicle reminders,
plant care, home maintenance, and recent activity. The overview and task page
must consume the same projections so counts and dates cannot drift.

## Compatibility And Failure Handling

- Legacy item-only JSON is loaded into `LifeWorkspace.items` with empty domain
  lists.
- Existing item-only ZIP import remains valid.
- Missing or malformed optional domain records are skipped with a localized
  warning; valid items and other domains remain loadable.
- Failed archive extraction leaves the existing workspace unchanged.
- Deleting a parent record must not silently delete shared resource files until
  references are reconciled.

## Trade-offs

- Domain-specific models add more code than reusing `LifeItem`, but prevent the
  nonsensical home/vehicle editor and allow domain-specific child workflows.
- In-app reminders are cross-platform and deterministic; OS notifications stay
  deferred.
- The first stage prioritizes local data flow and useful actions over online
  automation, which matches the current no-cloud decision.

## Contracts Added After Review

### Identity, JSON types, and migration

- Every record has a non-empty string `id`, `createdAt`, and `updatedAt`.
- IDs are unique within each collection and merge keys are `(collection, id)`;
  a vehicle ID may not collide with a plant ID.
- Dates are ISO-8601 local calendar dates for user-entered due dates and UTC
  timestamps for `createdAt`/`updatedAt`. Display uses the current locale.
- Amounts are JSON numbers with a sibling three-letter `currency`; fuel and
  charging quantities carry explicit `unit` values (`L`, `kWh`, or `other`).
  Vehicle distance uses `km` internally and is converted only for display.
- The canonical file is `lifetool/workspace.json`. If it exists and has a
  valid `lifetool-workspace` format, it wins over the legacy `items.json` and
  SharedPreferences key `lifetool.items.v1`. Otherwise the first valid legacy
  source is migrated and the canonical file is written with a migration marker.
- Canonical writes use a temporary file plus replace/rename; a failed replace
  leaves the previous valid file untouched.
- Legacy item lists, item-only JSON envelopes, old item ZIPs, and Base64 image
  fields are loaded into `LifeWorkspace.items`; all other collections default
  to empty lists.

### Typed child records

Child records use explicit classes, not untyped maps:

- `HomeAsset`: id, homeId, kind (`room`, `appliance`, `utility`, `document`),
  name, room, status, nextMaintenance, cost, notes, imagePaths, updatedAt.
- `HomeMaintenance`: id, homeId, title, dueDate, repeatRule, cost, notes,
  completed, imagePaths, updatedAt.
- `VehicleFuelEntry`: id, vehicleId, date, odometerKm, quantity, unit,
  amount, currency, station, notes, imagePaths.
- `VehicleChargeEntry`: id, vehicleId, date, odometerKm, energyKwh, amount,
  currency, provider, durationMinutes, notes, imagePaths.
- `VehicleMaintenanceEntry`: id, vehicleId, title, date, odometerKm,
  nextDueDate, nextDueOdometerKm, amount, currency, provider, notes,
  imagePaths.
- `VehicleParkingEntry`: id, vehicleId, startAt, endAt, location, amount,
  currency, notes, imagePaths.
- `VehicleExpenseEntry`: id, vehicleId, date, category, amount, currency,
  notes, imagePaths.
- `VehicleDocument`: id, vehicleId, kind (`insurance`, `inspection`,
  `registration`, `other`), expiryDate, notes, imagePaths.
- `PlantCareEvent`: id, plantId, kind (`water`, `fertilize`, `prune`,
  `pest`, `repot`), date, notes, imagePaths.
- `PlantHarvestEvent`: id, plantId, date, quantity, unit, notes, imagePaths.
- `LifeTask`: id, domain, linkedId, title, dueDate, repeatRule, priority,
  completed, notes, imagePaths, createdAt, updatedAt.

All records have explicit `toJson/fromJson` defaults. Malformed optional child
records are skipped with a localized warning while valid collections load.

### Repeat and projection rules

- `repeatRule` is a closed value: `none`, `daily:N`, `weekly:N`,
  `monthly:N`, or `yearly:N`, where `N` is a positive integer.
- Completing a repeating task advances its due date from the previous due date
  by one interval; missed periods are not silently multiplied.
- Plant next-care dates are `lastCareDate + intervalDays`.
- Vehicle reminders are due when either next date or next odometer is reached.
- Due means `dueDate <= today` in the user's local calendar. Projections sort
  overdue first, then by due date, and expose a stable route target and action
  (`complete`, `water`, `fertilize`, `addMaintenance`, or `open`).
- Dashboard projections are capped to five cards per section and include a
  `viewAll` route. Detail pages provide direct actions to create linked tasks.

### Archive, resources, and import transaction

- New ZIP archives contain authoritative `workspace.json`, compatibility
  `backup.json` containing the item-only projection, `manifest.json`, and
  resources under `images/`. Import prefers a valid workspace file, then falls
  back to legacy `backup.json`/`items.json`.
- `manifest.json` records format/version, entry count, resource count, byte
  sizes, and SHA-256 checksums. Duplicate archive entries, duplicate IDs per
  collection, unsafe paths, and checksum mismatches are rejected.
- First-stage "documents" are image attachments with a typed document role;
  arbitrary PDF/file attachments and a generic document picker are deferred.
  This keeps all user-selected media on the existing Huawei Photo Picker path.
- Import first decodes and validates in memory, then extracts to a temporary
  directory. It rewrites collisions and all nested references, shows a
  per-domain preview, and only after confirmation atomically commits resources
  and workspace. Cancel or failure removes only the temporary directory.
- A task whose linked parent is absent is retained as an unlinked task and is
  shown in the task page; deleting a parent never deletes a shared resource
  until reference cleanup is proven.
