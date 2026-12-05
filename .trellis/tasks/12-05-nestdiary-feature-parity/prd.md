# Complete legacy NestDiary feature migration

## Goal

Implement the audited NestDiary functionality and data compatibility gaps in the canonical Flutter checkout after GitHub migration handoff.

## Requirements

- The user requested a functional audit of both legacy NestDiary directories on
  2026-12-05 and authorized the new workspace Codex to implement missing features
  after the directory migration is completed.
- Work only in E:/MyNewProjects/AppProjects/azurekiln-lifetool after the migration
  coordinator hands over a verified clean main revision.
- Treat ../archive/2026-12/12-05-github-workspace-migration/research/legacy-feature-audit.md as
  the evidence index. It records 43 client capabilities (3 complete, 14 partial,
  26 missing), 9 backup/data compatibility checks, and 11 cloud/OSS checks.
- Preserve existing Flutter UI and behavior except where a specific audited
  feature requires a scoped change. Preserve all export, filter and list modes.
- Preserve both legacy directories; each contains unique source. Never publish
  raw legacy backend configuration because it contains credentials.
- Implement source data conversion and complete workspace backup/restore before
  adding further feature domains. Retain original IDs and relationship integrity.
- Distinguish reachable legacy features from dormant or unfinished legacy code.
  Do not describe a dormant page as a removed, previously working user flow.
- Follow the repository cloud-only execution rules and use four Herdr Pi workers
  plus a watchdog, with disjoint file ownership and reset before 100 turns.

## Acceptance Criteria

- [ ] New coordinator acknowledges the exact migration SHA and feature audit.
- [ ] L01-L11 from the audit are mapped into scoped child tasks with evidence.
- [ ] Legacy JSON fixtures import without losing identifiers, relationships,
  dates, money units or media references; rejected records are explicitly reported.
- [ ] Settings backup/restore covers items, homes, vehicles, plants and tasks,
  including workspaces with no items.
- [ ] Each implemented legacy capability has a reachable, reviewed UI path and
  persistent data behavior, with GitHub Actions verification.
- [ ] Code/workflow changes use PRs and merge only after all checks succeed.
- [ ] No build outputs, private keys, credentials or AI authorship trailers enter Git.
- [ ] The feature matrix is updated with commit and CI evidence as work completes.

## Notes

- Keep `prd.md` focused on requirements, constraints, and acceptance criteria.
- Lightweight tasks can remain PRD-only.
- For complex tasks, add `design.md` for technical design and `implement.md` for execution planning before `task.py start`.
