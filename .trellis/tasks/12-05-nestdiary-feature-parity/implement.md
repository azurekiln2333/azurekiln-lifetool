# Implementation handoff

- Wait for explicit migration handoff from Herdr w93:p1 to w92:p1.
- Read AGENTS.md, the feature audit, and the existing in-progress backup and
  batch-entry task records; do not mark older work complete without evidence.
- Create scoped L01-L11 child tasks and select the highest-priority data safety
  task first. User already authorized continuing; do not request a second approval.
- Create feature branches/worktrees only in the permitted Temp location.
- Delegate four workers with clear file ownership; keep shared-file integration
  with one writer. Save complete briefs for watchdog session recovery.
- Run all tests, analyzers, builds and dependency setup on GitHub Actions only.
- Commit each completed change, push, open a PR, resolve remote CI failures,
  merge green PRs, and retain evidence in the feature audit/task records.
- Restore the repository to only main and no open PRs when a work unit completes.

No legacy feature implementation belongs to the old checkout migration task.
