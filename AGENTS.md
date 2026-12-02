<!-- SPECKIT START -->
For additional context about technologies to be used, project structure,
shell commands, and other important information, read the current plan
at specs/018-release-0-16-4-hardening/plan.md
<!-- SPECKIT END -->

> **Canonical project instructions**, readable by any AGENTS.md-aware tool
> (Codex, Cursor, Copilot, Gemini CLI, Aider, Windsurf, …). For Claude Code,
> `CLAUDE.md` is a one-line `@AGENTS.md` import — edit shared project rules
> here, not there. The SPECKIT marker block above is vendor-managed by
> `specify init` in both files; do not hand-edit it.

## Primary Design Reference

The canonical "north star" for this bridge's overall design direction is:

  **[Spec Kit vs Superpowers — A Comprehensive Comparison & Practical Guide to Combining Both](https://dev.to/truongpx396/spec-kit-vs-superpowers-a-comprehensive-comparison-practical-guide-to-combining-both-52jj)**

On any architectural question (which layer owns what, when each tool applies,
how they combine), consult this article first. The bridge codifies its
combination pattern: Spec Kit owns WHAT (constitution → spec → plan → tasks);
Superpowers owns HOW (TDD, worktrees, subagents, review). `tasks.md` is what
Superpowers' `executing-plans` is designed to consume — this is the contract
the bridge implements.

The article also warns that Superpowers auto-trigger can derail sessions; the
bridge therefore uses **explicit** invocation of Superpowers skills at named
phases, dispatched by each agent's bridge `SKILL.md`.

## Supported Host Environments

This repo supports two equivalent dev environments. Pick whichever matches your host:

| Environment | Required tools | Default script flavor | One-time bootstrap (after clone) |
|---|---|---|---|
| Windows PowerShell 5.1+ | `git`, `pwsh`, `gh`, `jq`, `specify` CLI 1.4.6 for repo bootstrap (bridge runtime floor remains `>=0.8.10`) | `ps` | `specify init --here --integration claude --script ps --extension git --extension agent-context --force` |
| WSL2 Ubuntu bash 5.2+ (incl. checkouts under `/mnt/c/...`) | `git`, `bash`, `gh`, `jq`, `specify` CLI 1.4.6 for repo bootstrap (bridge runtime floor remains `>=0.8.10`; Linux bash verified on 1.4.6) | `sh` | `specify init --here --integration claude --script sh --extension git --extension agent-context --force` |

**Spec Kit 0.10.0 migration notes**: the git extension is now opt-in —
`specify init` no longer auto-installs it (and the old `--no-git` flag was
removed), hence the explicit `specify extension add git` step above; skip it
only if `specify extension list` already shows git (e.g. a pre-0.10 install).
The legacy `--ai`, `--ai-skills`, and `--ai-commands-dir` init flags were
removed in favor of `--integration <key>`. `init-options.json` renamed
`branch_numbering` → `feature_numbering` (deprecated-but-honored on read);
bridge scripts never read this field, so bridge behavior is unaffected.

**Spec Kit 1.4.6 notes**: repository bootstrap installs both explicitly
used bundled extensions through repeatable `--extension` flags (tracked sources:
`git` 1.0.9, `agent-context` 1.0.3). `taskstoissues` is no longer a core command;
it ships in the bundled `github` extension, which this repository does not
install. Extensions cannot ship workflows, so the bridge ships a workflow
overlay for the bundled `speckit` workflow instead. A preset that replaces a
core command's hook section (for example the bundled `lean` preset) also drops
the bridge guard for that command. The bridge itself still ships only `ps` and
`sh` flavors and keeps its runtime floor at `>=0.8.10`. Keep using the
temporary-copy `--dev` registration path below when validating against older
0.9.x/0.10.x installs.

The bootstrap regenerates `.specify/scripts/<flavor>/` and the vendor-managed
`.{claude,agents}/skills/speckit-{analyze,checklist,clarify,constitution,converge,implement,plan,specify,tasks,git-commit,git-feature,git-initialize,git-remote,git-validate,agent-context-update}/`
slash-command skill files — these are **gitignored** as install-time state
(see `.gitignore` "Spec Kit install-time generated state" block and
[`specs/009-wsl-dev-env-alignment/spec.md`](specs/009-wsl-dev-env-alignment/spec.md)
Clarifications Q1+Q2 Policy for the rationale). Same idea for
`.specify/init-options.json`, `.specify/integration.json`, and
`.specify/integrations/*.manifest.json` — all per-developer install state.
Spec Kit 0.16.1+ also manages `.specify/.gitignore`, which keeps
`.specify/feature.json` and extension `local-config.yml` overrides machine-local;
the policy file itself is tracked and shared.

As of Spec Kit v0.9.1, coding-agent context updates live in the bundled
`agent-context` extension. This source repo tracks `.specify/extensions/agent-context/`
alongside the bundled `git` extension because `.specify/extensions.yml` references it;
the per-agent `speckit-agent-context-update` skills remain generated install state
and are gitignored. The multi-context configuration updates both the
canonical `AGENTS.md` marker and the `CLAUDE.md` import marker without making
either generated integration file project-authoritative.

**Project deliverable** (committed, NEVER regenerated by `specify init`):
`.claude/skills/speckit-superpowers-bridge/` and
`.agents/skills/speckit-superpowers-bridge/` are the bridge skill files
themselves — they ARE this project's product.
The source extension at `.specify/extensions/speckit-superpowers-bridge/` is
also the product source in this repository. Do not install the published ZIP
back into this same checkout unless intentionally testing replacement behavior;
it uses the same extension ID and target directory. If local install metadata
needs refreshing after `specify init --here ... --force`, re-register the local
source from a temporary copy outside `.specify/extensions/speckit-superpowers-bridge/`
(`specify extension add --dev <tmp>/speckit-superpowers-bridge`). Do not pass
the in-repo target directory itself as the `--dev` source: Spec Kit 0.9.x removes
the target before copying, so source=destination deletes the source tree. Test
release ZIP installs in a separate consumer project or `../test_specify_superpower`.

### Running the smoke-test suite

- **WSL bash** (primary as of 009): `bash tests/run-all.sh` (or `for f in tests/test-*.sh; do bash "$f" || exit 1; done`). The v1.3.0 source suite contains 9 tests and normally completes in seconds.
- **Windows PowerShell**: prior to 009 the suite was `tests/test-*.ps1`; those files have been replaced by bash ports. PowerShell maintainers either invoke `bash tests/run-all.sh` from a WSL/git-bash shell or port the suite back to PowerShell as a future feature if needed.

### Common gotchas

- **CRLF on `/mnt/c/...`**: WSL git with no `core.autocrlf` set sees Windows-side CRLF as-is. The repo's `.gitattributes` declares `*.sh text eol=lf` and `*.ps1 text eol=crlf`; if a `git status` shows phantom-M on text files after clone, set `git config --local core.autocrlf input` once and re-check out. Files we already keep clean: every `*.sh` (verified LF), the `.specify/extensions/git/scripts/powershell/*.ps1` (verified CRLF).
- **Proxy on WSL**: if `gh` or any HTTPS-touching bridge step fails on WSL but works on Windows, the corporate proxy is likely Windows-side only. Set `https_proxy=http://...` in your WSL shell (or `~/.bashrc`).

## User-Facing Language Routing

- Detect the user's dominant language from the latest user message.
- Translate user intent to English internally before planning, tool use,
  subagent prompts, delegated agent instructions, and implementation reasoning.
- Keep internal prompts, delegated agent instructions, code comments unless
  otherwise appropriate, commit messages, command IDs, paths, schema fields,
  and logs in English.
- Translate user-facing assistant messages back to the detected user language.
- If the user explicitly requests a response language, that explicit request
  overrides automatic detection.
- Preserve literal code, commands, filenames, JSON/YAML keys, quoted source
  text, and API names without translation.
- For mixed Chinese/English messages, respond in the language used for the main
  request; if unclear, prefer the user's last sentence language.

## Spec Kit + Superpowers Bridge

- Spec Kit owns design-time artifacts: `.specify/memory/constitution.md`, `specs/<feature>/spec.md`, `specs/<feature>/plan.md`, `specs/<feature>/tasks.md`, checklists, and analysis.
- Superpowers owns implementation discipline: isolated workspaces, TDD, systematic debugging, task execution, code review, verification, and finishing the development branch.
- `specs/<feature>/tasks.md` is the only requirements and completion contract. The bridge may create a disposable Superpowers adapter for native heading-based execution, but it must not replace Spec Kit `plan.md` or `tasks.md`. Do not use Superpowers `writing-plans` to replace them once they exist.
- When `.specify/superpowers-handoff.json` declares `"status": "ready"` or `"executing"`, do not run `speckit.implement`; execute the listed `tasks.md` through the bridge SKILL (`/speckit-superpowers-bridge` on Claude Code, `$speckit-superpowers-bridge` on Codex) instead. Spec Kit's bundled `speckit` workflow reaches the bridge through the overlay at `.specify/extensions/speckit-superpowers-bridge/workflows/speckit-superpowers-bridge-overlay.yml`.
- If implementation reveals missing or wrong requirements, stop implementation, mark the handoff `blocked`, and return to Spec Kit to update `spec.md`, `plan.md`, or `tasks.md`.
- When an active Spec Kit feature has `spec.md`, `plan.md`, and `tasks.md`, Superpowers `brainstorming` and `writing-plans` are disabled for that feature unless the user explicitly says to discard or replace the Spec Kit artifacts.
- Superpowers `subagent-driven-development` and `executing-plans` may run only through `speckit-superpowers-bridge`; the bridge maps Spec Kit `tasks.md` into disposable execution scaffolding when the native skill requires `Task N` headings.
- Before crossing these boundaries, run the platform-selected bridge guard (`scripts/powershell/guard-command.ps1` for `ps`, `scripts/bash/guard-command.sh` for `sh`); every allow/deny decision is logged in `.specify/bridge-events.jsonl`.
- Pass `-Actor codex` / `--actor codex` from Codex and `-Actor claude` / `--actor claude` from Claude Code when invoking bridge guard or handoff scripts.
- If actor is omitted, bridge scripts resolve actor in three steps: explicit actor argument → `SPECKIT_BRIDGE_ACTOR` env var → `"unknown"`.
- Command IDs and agent invocations are different: internal Spec Kit command IDs use dots such as `speckit.plan`; Codex uses `$speckit-plan`; Claude Code uses slash commands generated from skill names such as `/speckit-plan`. Bridge extension commands use the namespace `speckit.speckit-superpowers-bridge.*` (three retained: `execute`, `handoff`, `guard`).
- `AGENTS.md` is the master bridge protocol and the canonical source for all shared project rules. `CLAUDE.md` is a one-line `@AGENTS.md` import (plus the Spec Kit vendor-managed marker block) and adds no Claude-specific supplement — anything Claude-relevant lives here.
- Do not hand-edit official generated `.agents/skills/speckit-*` or `.claude/skills/speckit-*`; put bridge-specific behavior in separate `speckit-superpowers-bridge` skills.
- Only one agent may own writes to Spec Kit control artifacts for an active feature at a time. Other agents may review only until ownership changes or the handoff is marked `blocked` for repair.
- **Patch-tier features** (constitution v1.4.0 §"Patch-Tier Features"): a feature that adds no new bridge surface, changes no protocol/schema/guard semantics, and targets a PATCH bump or docs-only change MAY use spec-lite (Context + FR + SC + Out of Scope), MAY merge plan phases, and MUST skip the self-authored `checklists/requirements.md`. Constitution Check, the tasks.md contract, green smoke suite, and the release sandbox gate stay mandatory. When in doubt, treat as full-tier.

## Auto-archive transitions

- `.specify/superpowers-handoff.json` is repo-scoped: at most one active handoff at a time. When a feature finishes, its terminal `complete` status remains in the file until a new feature starts.
- A `complete` handoff for a prior feature must NOT block contract changes on a different, new feature. The bridge guard treats `complete` as terminal-not-active; cross-feature requests are allowed.
- Use the platform-selected auto-archive helper (`auto-archive-handoff.ps1 -Actor <codex|claude>` or `auto-archive-handoff.sh --actor <codex|claude>`) to archive a `complete` handoff. The helper is idempotent: when status is not `complete`, it is a no-op success exit.
- Auto-archive snapshots the prior feature's Spec Kit artifacts under `.specify/bridge-snapshots/<snapshot-id>/`, clears `feature_directory`, and appends an `archive` event to `.specify/bridge-events.jsonl`. (The pre-0.3.0 `auto_archive` event type, `archive_history` field, and matrix-driven dispositions are no longer used.)

## Guard rules

The bridge guard at `.specify/extensions/speckit-superpowers-bridge/scripts/{powershell,bash}/guard-command.*` enforces 5 hardcoded rules (no matrix lookup):

1. Deny `speckit.implement` when handoff status is `ready` or `executing` for a feature; an archived handoff names no feature (mark the handoff `blocked` to implement with core `speckit.implement` instead).
2. Deny `superpowers:writing-plans` or `:brainstorming` when active feature has both `spec.md` and `plan.md` (absolute feature directories are used as-is).
3. Deny `speckit.constitution` when handoff status is `executing` (reached through the `before_constitution` hook).
4. Allow any other `speckit.*` command.
5. Default allow.

Adding a new rule is a one-line edit to the script. There is no external data file.

## Handoff schema

The v1 schema (post-0.3.0) is documented in `specs/006-trim-to-thin-bridge/contracts/handoff.v1.schema.json`. New writes emit only v1 fields. Reads tolerate older v2/v3 documents (unknown fields are silently ignored).

As of v0.4.2 (the minimum direct-upgrade baseline per CHANGELOG `[0.5.0] § Compatibility`), the bridge ships both `scripts/powershell/` and `scripts/bash/` flavors. The protocol, handoff schema, guard rules, and actor semantics are identical; `.specify/init-options.json.script` (`ps` or `sh`) chooses the runtime flavor. v0.4.0 / v0.4.1 are historical only — users on those versions should upgrade through v0.4.2 first or re-install fresh via the stable-alias URL `releases/latest/download/speckit-superpowers-bridge.zip`. As of v0.6.0, the marketplace `catalog-entry.json.download_url` is permanently decoupled to this stable-alias URL — future releases never edit `download_url`; only `version` bumps (see CHANGELOG `[0.6.0]` `### Changed`).

As of v0.5.0, every `update-handoff` and `guard-command` invocation prints a `[bridge state]` block to stdout (Feature directory / Status / Artifact owner / Actor / Pending tasks). Transitioning a feature to `complete` while non-deferred `^- \[ \] T\d+` tasks remain in tasks.md emits `[bridge] WARNING: ...` to stderr (exit code stays 0; the warning surfaces drift for the operator to resolve). Handoff event-log entries carry `prior_actor` for audit. See `specs/008-bridge-hardening-0-5-0/contracts/bridge-state-summary.md` for the full output contract.

## Install-time registries are local state, not tracked

`.specify/workflows/workflow-registry.json`, `.specify/workflows/*/workflow.yml`, and `.specify/extensions/.registry` are install-time generated state — each developer's `specify extension add` / `specify extension list` recreates them locally. As of v0.4.2 (003-bridge-cross-platform-scripts cleanup tail) they are gitignored and removed from the index; contributors who clone the repo will not see them on disk until first install, which is the intended workflow. Do not `git add -f` these files into the index.

## Release version-bump checklist

Every release MUST bump ALL of these files in the same release commit — the
tag-triggered release gate (`validate-release-readiness.ps1`) validates each
one and fails the workflow on any miss (v1.0.3 failed its first tag run
because the two `marketplace/` files still carried the prior version):

1. `.specify/extensions/speckit-superpowers-bridge/extension.yml` — `extension.version`
2. `extension.yml` — byte-identical catalog-facing copy of the bridge manifest
3. `marketplace/catalog-entry.json` — `version` + `updated_at` (`download_url` stays the stable alias; never edit it)
4. `CHANGELOG.md` — new `## [X.Y.Z]` section
5. `.specify/extensions/speckit-superpowers-bridge/verified-versions.json` — `bridge_version` + refreshed evidence rows
6. `README.md` + `README.zh-CN.md` — version badges, maintenance section, version-pinned install example
7. `marketplace/extensions-readme-row.md` — version string in the support summary
8. `marketplace/extension-submission-body.md` — `### Version`, baseline, support matrix, Proposed Catalog Entry (incl. `updated_at`)

The root `extension.yml` exists for the upstream community-catalog validator; the
nested copy remains the source used by this repository's Spec Kit bootstrap and
release builders. The release readiness validator and package smoke test require
the two files to remain byte-identical.

If the release gate fails on a tag: fix on a branch, merge to main, then
re-point the tag (`git tag -f vX.Y.Z <merge-sha> && git push -f origin vX.Y.Z`)
to re-run the workflow. The ZIP is deterministic and excludes `marketplace/`,
so a marketplace-only fix does not change the published asset SHA256.

After publication, submit the upstream catalog update as a github/spec-kit
**Extension Submission issue** using `marketplace/extension-submission-body.md`
as the body (precedent: v1.0.2 → issue #2848 → upstream PR #2852; v1.0.3 →
issue #2945). Do not open a direct PR against `extensions/catalog.community.json`;
upstream maintainers pin the version-specific download URL themselves.

Spec Kit 1.4.6 install notes for sandbox verification: `specify extension add`
requires the `--from <url>` flag form (a bare URL positional is treated as a
catalog id), and the install prompts interactively for trust confirmation
(`echo y |` for automation).

## End-user verification sandbox

`..\test_specify_superpower` (sibling directory to this source repo) is the canonical end-user simulation sandbox per constitution §"End-User Verification Sandbox" (v1.2.0+). Every feature that ships a release artifact MUST be verified there before its handoff transitions to `complete`: install the bridge via the published release URL (not local `--dev`), drive one full bridge cycle per supported platform (Windows PowerShell + Linux/macOS bash), and record outcomes in the feature's `quickstart.md` or `verification.md`. The sandbox catches install-time and cross-platform issues that in-repo smoke tests cannot — the same class of issues v0.4.0 hit during its three RC iterations.
