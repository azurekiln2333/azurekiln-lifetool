# Implementation Plan

## Ordered Stages

1. Freeze the versioned `LifeWorkspace` schema, typed child records, identity,
   units, repeat grammar, migration precedence, and JSON contract tests.
2. Add the repository envelope and atomic migration from `items.json`, the
   SharedPreferences item key, legacy JSON, and Base64 image records.
3. Extend full ZIP backup/import to carry the workspace and all referenced
   resources while retaining item-only compatibility. Land archive validation,
   checksum, collision, and transactional import tests in this stage.
4. Add the home list/editor/detail flow with maintenance and document child
   records.
5. Add the vehicle list/editor/detail flow with fuel/charge, maintenance,
   parking, expense, insurance, inspection, and document child pages.
6. Add the garden list/editor/detail flow with plant care actions, history, and
   care projections.
7. Add shared tasks, repeat handling, and `LifeAssistantInsights` projections.
8. Rebuild the overview page around quick actions and real cross-domain cards;
   keep existing generic items on their own navigation path.
9. Complete Chinese/English localization, settings entry points, attachment
   UI, and empty/loading/error states.
10. Add widget and unit coverage for separate editor routes, migrations,
   backup round trips, child records, and dashboard projections.
11. Run `flutter analyze`, `flutter test`, `git diff --check`, and the signed
    OHOS HAP build; inspect device-only Picker behavior separately.

## Parallel Worker Boundaries

- Worker A: workspace models, repository migration, and backup contract.
- Worker B: vehicle models and vehicle child workflows.
- Worker C: home, garden, and assistant dashboard UI.
- Main session: integrate shared navigation, localization, tests, conflict
  resolution, and final cross-layer review.

Workers must not edit the same files concurrently. Main session freezes the
schema and owns the aggregate/repository/transfer contracts first. Worker B
owns only vehicle child models/pages after the contract. Worker C owns only
home/garden pages. Main session owns dashboard, shared projections,
localization, integration, and final tests.

## Commit Sequence

- `docs: plan life assistant domain modules`
- `feat: add workspace domain persistence`
- `feat: add vehicle management workflows`
- `feat: add home and garden workflows`
- `feat: add assistant dashboard and linked tasks`
- `test: cover domain backup and insight projections`

Each commit is a coherent stage; no amend and no cloud-sync code.

## Rollback Points

- Revert the workspace adapter before changing the existing item repository if
  the migration cannot preserve old records.
- Keep archive format parsing backward-compatible before enabling new UI save
  paths.
- Land each domain page independently so a failing domain does not block the
  existing generic item list.
