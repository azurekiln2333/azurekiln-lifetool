# Life Assistant Domain Modules

## Goal

Turn Lifetool's first page into a useful local-first life assistant. Domain
records must be managed in domain-specific pages instead of forcing home and
vehicle records through the generic household-item editor.

## Background And Market Direction

Public product pages for Itemtopia and Sortly emphasize rooms, assets, photos,
receipts, warranties, service history, tags, custom fields, reports, and
insurance-ready records. Vehicle tools such as Simply Auto/Fuel Buddy separate
vehicles from household inventory and focus on odometer, fuel or charging,
expenses, maintenance, insurance, documents, and reminders. Gardening tools
usually center on plant profiles, light, watering, fertilizing, pests, and
seasonal plans.

Lifetool's differentiator remains local storage, Huawei system Picker support,
and a complete ZIP backup that carries records and resources together.

## Scope

### Life assistant home

- Replace the mostly static overview with real quick actions for adding a
  household asset, home record, vehicle, plant, and task.
- Show actionable local cards: overdue tasks, upcoming maintenance, vehicle
  service/inspection, plants needing care, and recently changed records.
- Every card has a primary action (complete, water, fertilize, add maintenance,
  or open), a `view all` destination, and no sample data.

### Home module

- Add an independent home page and home editor. It represents rooms, areas,
  utilities, appliances, maintenance records, documents, and home expenses,
  not a generic "住物品" entry.
- Support home records with name, type, room, status, next maintenance date,
  cost, notes, photos, and typed documents.
- Model a home profile separately from home assets such as rooms, appliances,
  utilities, and maintenance entries; allow recurring home tasks.

### Vehicle module

- Add a vehicle list, vehicle creation/edit page, and vehicle detail page.
- Vehicle fields include nickname, make/model, plate, VIN, odometer, fuel or
  energy type, purchase date, insurance/inspection dates, notes, photos, and
  documents.
- Vehicle detail has child workflows for fuel/charging, maintenance, parking,
  expenses, and documents. Each record has date, amount or odometer where
  applicable, notes, and optional photos/attachments.
- Surface next service, insurance, inspection, and recent cost summaries.

### Garden module

- Add a garden page and plant editor with plant name/species, location,
  sunlight, watering interval, last watered date, fertilizing interval,
  planting date, harvest date, health/pest notes, and photos.
- Add plant care actions for watering and fertilizing, plus upcoming-care
  cards, typed care events, and a harvest/season history.

### Shared tasks and transfer

- Add local tasks with title, domain, linked record, due date, repeat rule,
  priority, completion state, notes, and optional images.
- Allow task creation directly from a vehicle, home asset, plant, or item
  detail page with the link prefilled; completing a repeating task advances its
  next due date.
- Include home, vehicle, plant, task, and existing item records in full ZIP
  backup/import. Legacy item-only JSON and existing ZIP files remain readable.
- Keep all data in the application data directory; no cloud sync, account,
  remote database, or network dependency.

### Localization and UX

- All new visible strings support Simplified Chinese and English.
- Use separate editors for separate domains and keep settings as child pages.
- Preserve Huawei Photo Picker for images and Document Picker for backup files.

## Acceptance Criteria

1. The home screen has working quick actions and real summary cards for the
   current local records; an empty database has useful empty states.
2. Home records have a dedicated list/editor/detail flow and are not created
   through the generic item editor.
3. Users can create multiple vehicles and manage fuel/charging, maintenance,
   parking, expenses, insurance/inspection, documents, and photos per vehicle.
4. Users can create plants and record watering/fertilizing, light, health,
   harvest, photos, and next-care dates.
5. Tasks can be created, completed, repeated, and linked to a home, vehicle,
   plant, or generic item record; due tasks appear on the assistant home.
6. Complete ZIP backup round-trips all new domain records and their image or
   document resources without overwriting unrelated local files.
7. Old item JSON, old item-only ZIP, and existing generic item workflows remain
   readable and usable.
8. `flutter analyze`, `flutter test`, `git diff --check`, and the signed OHOS
   HAP build pass; tests cover model migration, persistence, backup round trips,
   task projections, and domain-specific editor entry points.

## Out Of Scope

- Cloud sync, accounts, remote databases, online recognition, OCR, and remote
  price lookup.
- OS push notifications; the first version uses an in-app task and due-date
  surface.
- Pet, health, travel planning, shopping, and finance as independent modules.
  They can reuse the task and attachment contracts in a later child task after
  the home/vehicle/garden foundation is stable.

## Planning Decision Needed

The recommended boundary is to implement the complete local foundation plus
home, vehicle, garden, and shared tasks first, then add pet/health/shopping as
separate modules. This keeps each module real and testable instead of creating
many empty pages. The implementation starts after the user approves this
planning summary.
