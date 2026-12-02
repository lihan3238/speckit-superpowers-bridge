# Implementation Plan: Issue Fixes and Latest Upstream Alignment

**Branch**: `021-issue-fixes-latest-upstreams` | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

## Summary

Fix issues #19–#22 in both script flavors, register the guard on `before_constitution`, deny core implement for `ready` handoffs, ship a workflow overlay for the bundled `speckit` workflow, align the Superpowers adapter with 7.0.2, refresh tracked Spec Kit sources to 1.4.6, and publish v1.4.0.

## Technical Context

**Language/Version**: Bash >=4.0, Windows PowerShell 5.1+, Markdown/YAML/JSON; development CLI Spec Kit 1.4.6

**Primary Dependencies**: Spec Kit v1.4.6, Superpowers v7.0.2, jq >=1.6, GitHub CLI

**Testing**: `bash tests/run-all.sh`, new `tests/test-feature-directory-resolution.sh`, extended guard and adapter tests, `tests/test-release-powershell.ps1` (hosted Windows gate), release-readiness validator and self-tests, ShellCheck, sibling sandbox

**Target Platform**: WSL/Linux bash, Windows PowerShell 5.1+, macOS bash; Codex and Claude Code

**Constraints**: Keep handoff v1, actor semantics, 3 commands, stable-alias URL, and the `>=0.8.10` runtime floor. No new script, state file, or runner. PowerShell changes are verified with native Windows PowerShell 5.1 through WSL interop and by the hosted Windows release gate.

## Constitution Check

| Principle | Check | Status |
|---|---|---|
| I. Lightweight & Repo-Local | One overlay YAML and one hook registration; no daemon, service, or global state | PASS |
| II. Design/Implementation Separation | `tasks.md` stays the only requirements source; adapter numbering changes only execution scaffolding | PASS |
| III. Agent-Neutral Protocol | Claude and Codex peers stay identical apart from invocation spelling | PASS |
| IV. Smooth Bidirectional Handoff | Handoff v1 fields unchanged; `ready` resolution follows the active feature | PASS |
| V. Vendor-Managed Boundaries | Vendor sources refreshed from Spec Kit 1.4.6; generated skills untouched | PASS |
| VI. Native-First Compatibility | Uses Spec Kit's own `before_constitution` event and workflow overlay mechanism | PASS |

> **Release gate**: the published v1.4.0 ZIP is installed from its public URL in `../test_specify_superpower` before the handoff completes. The Windows row uses native Windows PowerShell 5.1 through WSL interop plus the hosted Windows gate.
>
> **Native-First gate**: (1) Upstream already dispatches `before_constitution` and composes workflows through overlays, so the bridge only registers a hook and ships an overlay file. (2) Extensions cannot ship workflows upstream today, so an overlay is the upstream-supported place; no runtime is added.

## Complexity Tracking

| Addition | Why needed | Simpler alternative rejected because |
|---|---|---|
| `workflows/speckit-superpowers-bridge-overlay.yml` | The bundled workflow's implement step is denied for handed-off features | Docs only would leave the bundled workflow unusable in bridged repositories |
| `before_constitution` hook (6 hooks) | Guard rule 3 was unreachable | Removing rule 3 would allow constitution edits during execution |
