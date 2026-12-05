# Migrate LifeTool to GitHub and canonical workspace

## User authorization and scope

The user authorized task creation, implementation, public GitHub publication,
cloud CI, migration, and Herdr handoff without further confirmation on 2026-12-05.
Preserve the existing application behavior and all pending source changes.
Do not run local builds, tests, analyzers, dependency installs, or packaging.

## Acceptance criteria

- Publish the complete portable source and durable Trellis records to the public
  repository azurekiln2333/azurekiln-lifetool. No build products, credentials,
  raw session logs, or AI commit signatures may enter the public repository.
- Track Trellis 0.6.17, .trellis/.developer, and Claude/Codex/Pi integrations.
- Use GitHub-hosted CI on pull requests and main. Adopt the signing separation
  used by qflistudio-next and the private qflistudio-release repository.
- Push the verified old checkout before cloning/pulling into
  E:/MyNewProjects/AppProjects/azurekiln-lifetool.
- Verify old checkout, new checkout, and GitHub have the same commit and tree,
  clean portable source, and complete original application source.
- Record every remaining worktree and whether the old directory can be removed.
- Hand off through Herdr to the new workspace Codex (gpt-6-astra, ultra),
  four Pi workers (newapi/gpt-6.1-sol, max), and one Pi watchdog
  (newapi/deepseek-v4.1-flash). Monitor errors and the 100-turn session limit.
- Finish with only main, no open PRs, and successful workflows for main HEAD.

## Goal

Preserve existing source and Trellis records in a public GitHub repository, establish cloud-only CI and QFLI signing policy, verify three-way source equality, and hand off to the canonical Herdr workspace.

## Requirements

- TBD

## Acceptance Criteria

- [ ] TBD

## Notes

- Keep `prd.md` focused on requirements, constraints, and acceptance criteria.
- Lightweight tasks can remain PRD-only.
- For complex tasks, add `design.md` for technical design and `implement.md` for execution planning before `task.py start`.
