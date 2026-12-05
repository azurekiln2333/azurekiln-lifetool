# GitHub and workspace migration acceptance

Recorded on 2026-12-05. This final source acceptance supplements, rather than
replaces, `source-preservation-audit.md`, whose evidence is scoped to 111f167.
The bookkeeping commit containing this record changes only Trellis documents.
Its own exact HEAD, successful runs and final ownership release are supplied in
the coordinator's Herdr handoff after both checkouts have pulled that commit.

## Accepted source and cloud evidence

- Public repository: `azurekiln2333/azurekiln-lifetool`.
- Old checkout: `D:/MyOtherNewProj/lifetool`.
- Canonical checkout: `E:/MyNewProjects/AppProjects/azurekiln-lifetool`.
- Old/new/GitHub main: `ef49b538bc16a3df1a374469cc73dd393de490ce`.
- Tree: `5ca14122843f0bf946bc631de16cb44a5b353058`.
- PR #1 work commit: `c8a744eb22564e4917057f8e6d7dd83936c94b66`, same tree.
- PR Cloud CI `47514865507` and OHOS CI `47514865646`: success.
- Main Cloud CI `47516873349`: push/main, exact SHA above, attempt 1,
  completed/success. Guard, analyze/test and Android, Windows, Linux, macOS,
  iOS and Web package jobs succeeded. Tag-only publication was skipped.
- Main OHOS CI `47516873432`: push/main, exact SHA above, attempt 1,
  completed/success; job `145664274436` succeeded.
- macOS job `145664692537` completed successfully; its earlier queued state
  is superseded by the completed run evidence.

Artifact metadata was read from GitHub; packages were not downloaded locally.

| Platform | Artifact ID / name | Bytes | SHA-256 digest |
| --- | --- | ---: | --- |
| Android | `15932350252` / `lifetool-android-ef49b538bc16a3df1a374469cc73dd393de490ce` | 27144816 | `20d2bab49e2d4713a3e764caa4d1fe1c3dd3bb2b629396058f30bda935b01d63` |
| OHOS | `15931920314` / `lifetool-ohos-ef49b538bc16a3df1a374469cc73dd393de490ce` | 21985104 | `2b33b969d78f982d7d069327dd9d1e07c6d8cfa4202db1ba3996235c07975b6d` |

The workflow contract is `.github/release-artifacts.json`. OHOS cloud inspection
checks unsigned ARM64 HAP and APP, package identity and decoded payload equality.
The native SDK floor remains `5.1.0(18)`; Android applicationId and OHOS bundleName
remain `com.example.lifetool`. Artifact names alone are not identity evidence.

## Independent preservation checks

- Both checkouts are clean on main, with only main/origin/main, no open PR and
  one registered worktree each (the checkout itself); additional worktrees: 0.
- Both fetch and push URLs use the specified GitHub repository. The new
  checkout was cloned from GitHub; no old `.git`, build/cache or runtime copy
  was used to populate it.
- Each checkout has 599 tracked files at the accepted source SHA, including
  `lib/` 48 and `test/` 5. All files match Git blobs after clean filtering.
  509 files match raw bytes, 90 differ only in LF/CRLF, other differences: 0.
- None of the initial 111 tracked paths was deleted.
- Tracked integrations: Trellis 104, shared `.agents` 46, Claude 53, Codex 8,
  Pi 8. `.trellis/.version` is 0.6.17. Developer identity and all three platform
  integrations are tracked and not ignored.
- Tracked build products, runtime/cache/log files and credential/certificate
  candidates: 0. The template manifest excludes raw sessions and Python caches.
- All 41 reachable commits have no AI/Claude author identity or authorship
  trailers; the PR description has no AI attribution.
- Maintained `lifetool_ohos/` contains 34 tracked source files, including the
  custom photo picker and EntryAbility. Ignored root `ohos/` contains only local
  SDK properties and a generated plugin registrant with no unique handwritten
  source. Ignored SDK dependencies match installed SDK files.

## Private recovery and old-directory decision

The private recovery directory is to be moved intact, without deletion, from
`E:/MyNewProjects/Temp/azurekiln-lifetool-migration-20261205` to
`E:/MyNewProjects/Temp/ARecyclerBin/azurekiln-lifetool-migration-20261205` after
the old watchdog is stopped and its process dependencies are cleared.

It contains a pre-sanitization recovery bundle and must remain private. Old
unreachable Git objects and ignored
`lifetool_ohos/.hvigor/outputs/sync/output.json` also retain sensitive historical
or generated signing values. Never copy these into the canonical clone or CI.
The public history and current build profile were sanitized before publication.

Five local preference/helper files (13145 bytes total) are preserved under
`local-only-preservation`, with matching source/copy/manifest SHA-256 values:
`.tools/flutter.ps1`, `lifetool_ohos/.idea/.deveco/cxx/.clang-format`,
`lifetool_ohos/.idea/workspace.xml`, `.idea/runConfigurations/main_dart.xml`
and `.idea/workspace.xml`.

After the final bookkeeping commit is synchronized, its CI is successful,
private recovery is archived and ownership is released, the old LifeTool
checkout is no longer needed for source preservation and the user may remove it.
No agent deletes that directory. Both `D:/MyOtherNewProj/NestDiary` and
`D:/MyOtherNewProj/NestDiary - 副本` must remain: each contains unique legacy
source needed for the follow-up implementation.

## Production signing boundary

Central registration is complete for `lifetool`, bundle/application ID
`com.example.lifetool`, profile secret `OHOS_PROFILE_LIFETOOL`.
Registration PR #8 merged at `0c29e26fb968661526cd68c10f851092f51e08eb`,
with successful checks `47508141960` and `47508503421`. The later central main
revision supplied by its coordinator is
`7f4ba34a65dc8a812d1ca8fbec97dcbfb593e410`.

The existing successful names-only inventory is empty: 0/11 required secrets.
Shared Android signing values, OHOS signing values, the app-specific profile
and the release token have not been provisioned. Production fingerprint equality
and real central acquisition/signing acceptance remain unverified. Apple and
Windows production signing are not implemented in that central service.
No secret values were read and no production signing dispatch was performed.
The credential owner provisions secrets; do not infer acceptance from fixtures
or from the source repository's successful package workflows.

## Follow-up and Herdr handoff

`12-05-nestdiary-feature-parity` preserves the audit of 43 client capabilities:
3 complete, 14 partial, 26 missing, plus 9 data/backup and 11 cloud/OSS checks.
Dormant and unfinished legacy code is distinguished from previously reachable
behavior. P0 is L01 inventory, L02 legacy schema/photo compatibility, then L03
complete workspace backup/restore UI. The design's L02/L03 labels now match
`legacy-feature-audit.md`. Unfinished old backup/batch/domain tasks stay active.

The canonical team is Codex `w92:p1` (gpt-6-astra ultra), four Pi workers
`w92:p2` through `w92:p5` (newapi/gpt-6.1-sol max), and watchdog `w92:p8`
(newapi/deepseek-v4.1-flash). Watchdog state and full recovery briefs live under
`E:/MyNewProjects/Temp/azurekiln-lifetool-watchdog-20261205`, independently of
the migration recovery directory. Rotate Pi sessions at 95 user turns before
the 100-turn ceiling, fully redispatch assigned scope, and recover stopped
transport/rate failures. After three concurrency failures use the prescribed
flash fallback; new tasks return to sol. Codex receives continue only after an
observed transport/rate stop. Plain idle is not an error.

The receiver already independently accepted the source SHA/tree/CI above and
the legacy audit. It remains read-only until the old coordinator supplies final
bookkeeping evidence and explicitly releases source/Git ownership via Herdr.
The new coordinator then assigns disjoint tasks and replaces standby recovery
briefs with complete task briefs before starting the four workers.

All application tests/builds/packages ran in Actions. One OHOS worker deviated
by running local `py_compile`, writing its output under Temp and removing it;
the coordinator disclosed and stopped that deviation. No local application
test/build/install was performed. Future validation follows the cloud-only rule.
