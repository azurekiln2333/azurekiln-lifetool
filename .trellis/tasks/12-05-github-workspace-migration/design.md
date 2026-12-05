# Design

## Boundary

The existing checkout has no remote and contains pending feature source,
untracked platform scaffolds and Trellis integrations. Its history contains
signing credentials in the HarmonyOS build profile. The behavior gap is source
preservation, safe publication and reproducible cloud validation.

Modify repository policy, ignore rules, Trellis platform setup, CI scripts and
workflows, and signing configuration only. Preserve existing application edits
as authored. Do not redesign screens or add unrelated application features.
Cloud failures may require narrowly scoped compatibility fixes supported by logs.

## Publication and migration

Sanitize only credential-bearing historical blobs before public publication.
Retain original Git recovery references locally and never push those references.
Publish a safe historical main baseline, then put pending code and workflow
changes on a migration branch and merge only after all PR checks succeed.
Track durable Trellis documents and developer identity; ignore sessions and caches.
Clone only from GitHub into the empty canonical directory after main is ready.

## Signing

Use the same public/private boundary as QFLI. Public cloud builds use unsigned,
ad-hoc, or temporary debug signing appropriate to the platform. Production
certificates and passwords remain in the existing private signing service.
Record actual certificate reuse support and any required app-specific profile.

## Coordination and rollback

The old Codex owns Git mutations and final integration. Four Herdr Pi workers
have disjoint assignments; watchdogs own monitoring only. Temporary audit and
recovery files live under E:/MyNewProjects/Temp/azurekiln-lifetool-migration-20261205.
Do not remove the old directory. Preserve recovery material until the user
accepts the migration. Rollback uses the original local Git recovery references.
