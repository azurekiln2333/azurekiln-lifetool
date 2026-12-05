# Development and cloud delivery

The canonical checkout is `E:/MyNewProjects/AppProjects/azurekiln-lifetool`.
The public source repository is `azurekiln2333/azurekiln-lifetool`.
Read `AGENTS.md` before making changes. All application validation, dependency
installation and packaging runs on GitHub-hosted Actions runners. Local work
is limited to source editing, Git, text and hash inspection, and Herdr.

## Source and Trellis preservation

Trellis is pinned to 0.6.17. Durable tasks, journals, specifications, templates,
scripts, `.trellis/.developer`, and Claude/Codex/Pi integration are versioned.
Runtime pointers, raw sessions, local overrides, credentials, caches and build
outputs are excluded. The user explicitly requested a portable developer identity.

The initial checkout had 23 unpublished commits. Thirteen referenced a HarmonyOS
profile containing private signing values. Only those profile fields and the
resulting descendant commit IDs were sanitized before public publication.
The sanitized historical baseline is `9099dbd31e0ec7ff42225e94cc728a5ede35e4b5`.
The source history, commit messages and existing uncommitted feature work were
preserved. A private recovery bundle remains outside the public repository.

`lifetool_ohos/` is the maintained HarmonyOS source. Root `ohos/` is generated
staging and remains ignored. Cloud builders generate machine-specific wrapper
and SDK paths on the runner.

## Cloud workflows

- `cloud-ci.yml` runs analysis and the complete Flutter test suite, then packages
  Android, Windows, Linux, macOS, iOS and Web. Flutter 3.50.0 is checked against
  framework commit `ab2912035e160d9cad6306df307576da6128ebdb`.
- `ohos-ci.yml` creates unsigned HarmonyOS HAP and APP source packages.
- Pull requests must pass all workflows before merge. Main is validated again
  at its exact commit. Artifacts, checksums and build provenance stay on GitHub.
- Review runs with `gh run list`, `gh run view <id>` and
  `gh run view <id> --log-failed`. Never download packages onto this PC.

## Signing service

Public CI follows the QFLI boundary: Android uses a temporary debug certificate;
Windows, Linux, iOS and HarmonyOS outputs have no production signature; macOS
uses an ad-hoc signature. Private production signing belongs to
`azurekiln2333/qflistudio-release`. Application IDs remain `com.example.lifetool`.

The central service registered `lifetool` in PR 8, work commit
`83aa5a217830b68927325086e44daa57f8a67f3c`, merged as
`0c29e26fb968661526cd68c10f851092f51e08eb`. Its PR Check run `47508141960`
and main Check run `47508503421` each passed all three jobs on attempt 1.
Those checks validated the service registration, not production certificates.

`.github/release-artifacts.json` is the schema-1 acquisition contract. The service
requires a successful non-PR run on attempt 1 at the exact requested main SHA,
matching APK and true unsigned HAP **and** APP artifacts. HAP alone is insufficient.

The service's names-only inventory on 2026-12-05 showed 0 of 11 required secrets:
four `ANDROID_*` signing entries, five `OHOS_*` key/certificate entries,
`OHOS_PROFILE_LIFETOOL`, and `RELEASE_GH_TOKEN`. The credential owner provisions
them with the private service's `scripts/set-secrets.ps1`. The OHOS profile must
match `com.example.lifetool` and the shared certificate. No production signing
was dispatched, and matching production certificate fingerprints has not been
verified. After credentials and exact source artifacts are ready, initial
acceptance uses `sign-release.yml` with `repos=lifetool`, `branch=main`, the
source SemVer without build metadata, and `publish=none`.

The central registration covers Android and HarmonyOS. It does not provide Apple
or Windows production signing. Those platform packages retain the public CI
signing status described above.

## Legacy functionality

The migration task research contains the NestDiary feature comparison. Existing
Flutter source preservation does not imply legacy feature parity. Implement
the recorded gaps only from the canonical checkout after migration handoff.
Both legacy NestDiary directories contain unique source and must be preserved.
