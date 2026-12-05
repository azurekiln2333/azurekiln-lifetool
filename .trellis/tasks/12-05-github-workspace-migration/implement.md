# Implementation

1. Inspect rules, Git status/history, ignored sources, Trellis and Herdr state.
2. Capture a source inventory; remove signing credentials from public history.
3. Configure the public GitHub remote and a safe main baseline.
4. Preserve existing feature edits and platform scaffolds on a migration branch.
5. Complete Trellis 0.6.17 platform integrations and portable tracking.
6. Add GitHub-hosted validation and package workflows; align signing policy.
7. Push each completed change, open a PR, inspect CI remotely and fix failures.
8. Merge only after PR checks succeed; monitor main workflows and clean branches.
9. Clone/pull into the canonical directory; compare commits, Git trees and hashes.
10. Configure the new Herdr team and watchdog, obtain handoff acknowledgement,
    record final evidence and inspect remaining worktrees and recovery material.

Local verification is restricted to reading text, Git metadata and file hashes.
All application tests, analyzers, builds and dependency resolution run in Actions.
Never download CI build artifacts to this PC.
