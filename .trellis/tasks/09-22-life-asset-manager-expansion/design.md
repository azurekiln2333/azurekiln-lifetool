# Design

## UI Structure

- Keep the existing shell but make the settings entry page a clean index with one title.
- Add a dedicated `MediaPreviewPage` route for full-screen image viewing. It owns the page controller, zoom state, image metadata, edge-to-edge overlay and a short fade-only route transition.
- Add a real reminders destination for expiry and warranty items, and a statistics child page driven from the current repository list.
- Keep item editing in one scrollable form, organized into identity, classification, location/value, dates/reminders, notes, and attachments sections.

## Data Model

Extend `LifeItem` with nullable/defaulted fields so old JSON remains valid:

- `favorite`, `archived`
- `tags`, `location`
- `purchasePrice`, `currency`
- `serialNumber`, `barcode`
- `reminderDays`
- typed attachment path maps in addition to existing main and instruction paths

Use the existing `details` map only for category-specific fields. Keep structured lifecycle fields typed so filtering and statistics do not parse arbitrary text in widgets.

## Data Flow

```text
Editor -> LifeItem -> ItemRepository -> Home shell
                         |             |-> Overview statistics
                         |             |-> Reminder projection
                         |             |-> Search/filter projection
                         `-> ZIP backup + typed resource paths
```

One projection helper should own reminder and statistics derivation so the dashboard and reminder page cannot disagree about due dates or archived items.

## System UI

- Configure `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` once at app startup.
- Use `SystemUiOverlayStyle` with transparent bars and explicit light/dark icon brightness based on the app theme.
- Wrap the preview route in `AnnotatedRegion<SystemUiOverlayStyle>` and use `SafeArea` only for controls, allowing the image itself to reach the display edges.

## Migration And Failure Handling

- `fromJson` defaults missing new fields; invalid optional values fall back to empty/null rather than rejecting the whole item.
- ZIP backup writes new fields and typed attachment paths; import restores resources under collision-safe local names.
- Removing an attachment should defer physical deletion until save, so cancelling an editor cannot break the existing item.
- Missing resources remain visible as localized placeholders and do not prevent the rest of the record from loading.

## Trade-offs

- In-app reminder projection is deterministic and cross-platform; OS notification scheduling is deferred because it requires platform-specific permission and lifecycle work.
- A fourth reminders destination adds real value and avoids overloading the overview; settings remain a child-page index rather than another top-level business destination.
