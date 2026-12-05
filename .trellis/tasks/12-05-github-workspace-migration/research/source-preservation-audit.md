# Source preservation audit

Read-only audit on 2026-12-05 at
`111f1679661d19d0cab1e084199f64c4c73c6bbe`, before the subsequent Android and
OHOS cloud compatibility work. The final migration must separately record the
exact main revision and compare both checkouts against it.

## Source and history

- 595 tracked files; none of the initial 111 tracked paths was deleted.
- 36 reachable commits; author and committer identity was consistently
  `lifetool-dev <dev@lifetool.local>`. No Claude, Co-Authored-By or Generated with
  authorship markers were found in commit metadata/messages.
- 464 reachable file objects were inspected. Checked private-key headers,
  token formats and nonempty signing-password patterns had zero matches.
- No tracked build packages, credential files, raw sessions or cache files were
  found. `git ls-files -ci --exclude-standard` returned no entries.

## Trellis and platform integration

- Tracked files: `.claude` 53, `.codex` 8, `.pi` 8, `.trellis` 103, `.agents` 46.
- `.trellis/.version` is 0.6.17. `.trellis/.developer` and all three platform
  settings/configuration entry points are tracked and are not ignored.
- All 220 protected snapshot paths remain present. The 198 durable files are
  tracked; the other 22 paths are three raw runtime sessions and 19 Python cache
  files, correctly ignored. Their paths/hashes were removed from the template
  manifest before publication.
- The manifest has 150 entries with existing tracked targets. 149 hashes match
  the current template files. The sole intentional customization changes
  `.trellis/workflow.md` from `(gitignored)` to `(versioned by project policy)`
  for the developer identity. Reverting only that sentence reproduces the stored
  template hash. The original 131 baseline entries remain unchanged and 19 new
  integration entries were added.

## Migration boundary

At this audit point the only worktree was `D:/MyOtherNewProj/lifetool`, on the
migration branch. The canonical checkout had not yet been populated. This audit
does not authorize deleting the old checkout. Final main CI, three-way source
equality and Herdr handoff must finish first. Both NestDiary source directories
remain necessary for the separately recorded feature-parity work.

The recovery bundle containing pre-sanitization history remains private outside
the repository. It must never be added to Git or uploaded.
