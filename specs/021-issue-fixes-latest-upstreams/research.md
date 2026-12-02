# Research: Issue Fixes and Latest Upstream Alignment

**Date**: 2026-12-02

## R1. Upstream baselines

**Decision**: Adopt Spec Kit v1.4.6 and Superpowers v7.0.2.

**Evidence**: `gh release list` shows Spec Kit `v1.4.6` (2026-12-01) and Superpowers `v7.0.2` (2026-11-03, commit `22f0b463e7a5e579904dd6211a520321035526f7`) as the latest stable releases. Local tools: `specify 1.4.6` (installed with `uv tool install`), Codex CLI `0.172.0`, Claude Code `2.1.334`.

## R2. Spec Kit 1.0.12 → 1.4.6 impact

**Decision**: No protocol change is forced by Spec Kit; refresh tracked sources and fix the issues.

**Evidence**:
- `git diff v1.0.12 v1.4.6 -- templates/commands/implement.md` is empty: hook filtering, `EXECUTE_COMMAND:`, and malformed-registry reporting are unchanged. `templates/{plan,spec,tasks,checklist,constitution}-template.md` are unchanged.
- `speckit.constitution` dispatches `hooks.before_constitution` (`templates/commands/constitution.md`), so registering the guard there makes rule 3 reachable (#19).
- The v1.4.6 `ExtensionManifest` validator accepts the bridge manifest with the new hook; `specify extension add --dev` installs it with 3 commands and 6 hooks.
- Bundled sources: `git` 1.0.1 → 1.0.9 (script fixes), `agent-context` 1.0.1 → 1.0.3. `.specify/.gitignore` adds integration package state.
- `taskstoissues` left core in 1.3.0 and now lives in the bundled `github` extension, which this repository does not install.
- Presets can replace a core command's hook section (for example the bundled `lean` preset), which also drops the bridge guard. Documented as a limitation.
- The community catalog now rejects floating `releases/latest/` download URLs; the submission body already proposes the pinned per-version URL.

## R3. Implement guard for `ready` handoffs (#21)

**Decision**: Deny `speckit.implement` while the handoff is `ready` or `executing` for a feature; `blocked`, `complete`, archived (`ready` with no feature directory), and no handoff stay allowed. Marking the handoff `blocked` is the documented opt-out.

**Rationale**: The handoff already declares `supersedes: ["speckit.implement"]` and the `before_implement` hook is described as blocking implement "for features handed off to Superpowers". Allowing core implement on `ready` let the bundled workflow skip the bridge silently. The maintainer chose this option.

**Alternative rejected**: Keeping the `ready` allowance and documenting it; it leaves the bundled workflow bypass in place.

## R4. Bundled workflow (#21)

**Decision**: Ship `workflows/speckit-superpowers-bridge-overlay.yml`, an overlay with `extends: speckit` that replaces the `implement` step with `speckit.speckit-superpowers-bridge.execute`.

**Evidence**: Spec Kit 1.4.6 extension manifests have no workflow kind, so an extension cannot install a workflow. `specify workflow overlay add <path>` installs a project-local overlay; in a 1.4.6 sandbox, `specify workflow resolve speckit` attributes the `implement` step to `project:speckit-superpowers-bridge`.

**Native-First**: Upstream already owns workflow composition through overlays; the bridge ships one data file and no runtime. Without the overlay, the workflow's implement step is denied by the guard.

## R5. Feature resolution and absolute paths (#20, #22)

**Decision**: For `ready` writes without a feature directory, read `.specify/feature.json` first, then the prior handoff. Use absolute `feature_directory` values as-is in both guards and in the PowerShell state summary. Relativize PowerShell paths only at a directory-separator boundary.

**Rationale**: `after_tasks` creates the handoff for the feature whose tasks were just generated, which `feature.json` names. Later transitions (`executing`, `blocked`, `complete`) continue the handoff's own feature. `bridge-status` already handled absolute paths; the guards did not.

## R6. Superpowers 6.4.2 → 7.0.2 impact

**Decision**: Keep the adapter, number its headings from the Spec Kit task ID, and stop repeating review and branch finishing.

**Evidence**:
- All 15 skill directories are unchanged in name; every bridge-invoked skill exists at v7.0.2.
- `task-brief` at v7.0.2 matches `^#+[ \t]+Task[ \t]` followed by an alphanumeric ID that contains a digit; checkbox lines are not tasks, so the adapter is still required. v6.4.2 matched `Task[ \t]+[0-9]+` and compared the number, so numeric IDs work on both.
- `executing-plans` keeps a ledger of `Task <N>: complete` lines and resumes by skipping those numbers. Numbering only unchecked tasks from 1 shifted numbers after checked tasks left a regenerated adapter, so a stale ledger could skip the wrong task. Numbering from the task ID (`T017` → `Task 17`) keeps numbers stable.
- `executing-plans` ends with a whole-branch review based on `requesting-code-review` and with `finishing-a-development-branch`; the bridge's explicit calls repeated both.
- 7.0.2 helpers resolve the repository from the current working tree, need at least one commit, and accept a plan file outside the repository.

## R7. Release version

**Decision**: Publish v1.4.0. A new registered hook, a changed guard rule, and a new packaged file are backward-compatible additions on the same protocol, so this is a minor release.
