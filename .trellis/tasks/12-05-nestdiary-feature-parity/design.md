# Legacy feature migration design

## Entry condition

Start only after the repository migration has produced matching old/new/GitHub
source trees and the old coordinator explicitly transfers ownership. This task
is planning-only in the old checkout. The new coordinator owns implementation.

## Source of truth and boundaries

Read the detailed feature audit in the archived migration task at
`../archive/2026-12/12-05-github-workspace-migration/research/legacy-feature-audit.md`. Preserve both
NestDiary source directories. Use the copied application's implementation as
reference, and inspect the original directory's unique 123pan/OSS utilities
separately. Extract behavior and schemas; never copy embedded credentials.

The Flutter app uses LifeWorkspace and the item/home/vehicle/plant/task models.
Add explicit schema adapters for legacy data. Preserve stable identifiers and
media relationships, and test conversions with sanitized fixtures in Actions.
Do not silently reinterpret NestDiary legacy exports as LifeTool item backups.

## Work sequence

1. Complete L01 inventory/fixtures and L02 legacy schema/photo adapters with
   validation and recovery behavior.
2. Complete L03 full workspace backup/restore UI wiring.
3. Scope the domain gaps L04-L11 as independently reviewable child tasks.
4. Keep dormant/unfinished legacy flows explicit and implement only after their
   expected user behavior is specified from source evidence.

## Parallel ownership

The new Codex coordinates integration. Assign Pi workers by disjoint task/file
sets following the audit's suggested four-worker split. Shared models, routes
and localization changes require a single named writer. Watchdog supervises
recoverable provider failures and session turn counts; it does not modify source.
