<!-- TRELLIS:START -->
# Trellis Instructions

These instructions are for AI assistants working in this project.

This project is managed by Trellis. The working knowledge you need lives under `.trellis/`:

- `.trellis/workflow.md` — development phases, when to create tasks, skill routing
- `.trellis/spec/` — package- and layer-scoped coding guidelines (read before writing code in a given layer)
- `.trellis/workspace/` — per-developer journals and session traces
- `.trellis/tasks/` — active and archived tasks (PRDs, research, jsonl context)

If a Trellis command is available on your platform (e.g. `/trellis:finish-work`, `/trellis:continue`), prefer it over manual steps. Not every platform exposes every command.

If you're using Codex or another agent-capable tool, additional project-scoped helpers may live in:
- `.agents/skills/` — reusable Trellis skills
- `.codex/agents/` — optional custom subagents

Managed by Trellis. Edits outside this block are preserved; edits inside may be overwritten by a future `trellis update`.

<!-- TRELLIS:END -->

# Repository execution and migration policy

Canonical checkout: E:/MyNewProjects/AppProjects/azurekiln-lifetool.
GitHub: azurekiln2333/azurekiln-lifetool (public).

- Follow C:/Users/lichengyu/.codex/AGENTS.md when it is available. These versioned rules also apply on fresh clones.
- Run all builds, tests, analyzers, dependency resolution, SDK installation, packaging and benchmarks only on GitHub-hosted Actions runners. Do not run them locally or in WSL. Do not download build artifacts to this PC.
- Local work is limited to reading/editing source, Git operations, text/metadata/hash inspection and Herdr coordination.
- Preserve all existing application features. Change only the requested scope; coordinate shared-file changes before editing.
- Keep durable Trellis tasks, specs, research, journals, scripts, version metadata and Claude/Codex/Pi integration in Git. Track .trellis/.developer by the user's explicit request. Ignore runtime pointers, raw sessions, caches and machine-only settings.
- Never commit build outputs, dependency caches, signing keys, passwords, tokens or machine-specific tool paths. Public CI uses unsigned, ad-hoc or temporary debug signing; production signing follows the private qflistudio-release service and existing certificate policy.
- Use GitHub as the only remote, for both fetch and push. Commit each completed change with an English Conventional Commit subject of at most 72 characters. Never add AI authorship trailers to commits or PR descriptions.
- Source and workflow changes require a branch and PR. Merge only after every PR check succeeds. Documentation and Trellis-only changes may go directly to main. Inspect status before staging; stage only the intended files.
- After every push inspect Actions using gh and resolve failures. Finish with only main, no open PR, and all workflows successful for main HEAD.
- Create temporary files/worktrees only below E:/MyNewProjects/Temp/<repository>-<purpose>-<YYYYMMDD>. After verified integration move them to E:/MyNewProjects/Temp/ARecyclerBin/; use git worktree move for worktrees. Do not delete source workspaces or files yourself.
- Herdr coordinator: gpt-6-astra with ultra or xhigh. Four Pi workers: newapi/gpt-6.1-sol with max. Watchdog: newapi/deepseek-v4.1-flash. Reset and fully redispatch a failed/disconnected/rate-limited Pi session or one approaching 100 turns. After three concurrency failures use deepseek-v4.1-flash for that task; restore sol for the next task.
- Report the conclusion first, then evidence: file and line, commit SHA, Actions run ID and job conclusions.
- Migration precedes legacy feature implementation. Audit D:/MyOtherNewProj/NestDiary and D:/MyOtherNewProj/NestDiary - 副本, record missing Flutter features, and hand that work to the canonical workspace coordinator after migration.