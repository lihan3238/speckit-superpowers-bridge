# Verification: Issue Fixes, Latest Upstream Alignment, and v1.4.0

**Feature**: `021-issue-fixes-latest-upstreams`

A PASS requires a command result, hosted run, or public artifact check.

## Source checks

| Check | Result | Evidence |
|---|---|---|
| Spec Kit CLI 1.4.6 | PASS | `specify --version` → `specify 1.4.6` (`uv tool install "specify-cli @ git+https://github.com/github/spec-kit.git@v1.4.6"`) |
| Spec Kit v1.0.12 → v1.4.6 audit | PASS | Implement hook sections and templates unchanged; `speckit.constitution` dispatches `before_constitution`; the v1.4.6 manifest validator accepts the bridge manifest |
| Superpowers v6.4.2 → v7.0.2 audit | PASS | Tag `22f0b463e7a5e579904dd6211a520321035526f7`; all invoked skill IDs exist; `task-brief` accepts `Task <number>` headings; `executing-plans` ends with review and branch finishing |
| Tracked source refresh | PASS | `git` 1.0.9 and `agent-context` 1.0.3 copied from a fresh 1.4.6 bootstrap; `.specify/.gitignore` refreshed; templates unchanged upstream |
| Issue regressions fail before the fix | PASS | `tests/test-feature-directory-resolution.sh` fails on the v1.3.0 `update-handoff.sh` (#20), `guard-command.sh` (#22), and manifest (#19); `tests/test-guard-hardcoded-rules.sh` fails on the v1.3.0 guard for the `ready` case (#21) |
| Full Bash suite | PASS | `bash tests/run-all.sh` → `All 10 bash smoke tests passed.` |
| ShellCheck | PASS | No new findings compared with the v1.3.0 tree (remaining findings are pre-existing info/warning items) |
| Release readiness (emulated) | PASS | Python replica of the `validate-release-readiness.ps1` checks for v1.4.0 reports no problems; PowerShell is not available in this WSL session |
| PowerShell changes | Pending hosted gate | `pwsh` could not be installed in this session; `tests/test-release-powershell.ps1` and the validator run in the tag-triggered Windows and Linux jobs |

## Pre-release sandbox (local v1.4.0 package)

| Sandbox | Integration | Result | Evidence |
|---|---|---|---|
| `../test_specify_superpower/v1-4-0-prerelease-claude-20261202T022152Z` | Claude Code | PASS | Spec Kit 1.4.6 init; `--dev` install of the extracted ZIP; 3 commands / 6 hooks; 20 PASS checks covering #19–#22, the `blocked` opt-out, readiness, and the overlay resolving `implement: project:speckit-superpowers-bridge` |
| `../test_specify_superpower/v1-4-0-prerelease-codex-20261202T022152Z` | Codex | PASS | Same cycle with the Codex integration; bridge skills generated under `.agents/skills/` |
| Live Codex CLI `0.172.0` | Codex | PASS | `codex exec` invoked `$speckit-speckit-superpowers-bridge-guard`; exit 1 with the `ready` deny reason; event logged with actor `codex` |
| Live Claude Code `2.1.334` | Claude Code | PASS | `claude -p` invoked `/speckit-speckit-superpowers-bridge-guard`; exit 1 with the `ready` deny reason; event logged with actor `claude` |

## Published artifact verification

Recorded after the `v1.4.0` tag is published.

## Known Blockers and Deferrals

- No native Windows sibling sandbox was run; Windows evidence is the hosted release gate.
- No live Superpowers execution was run; Superpowers 7.0.2 compatibility rests on the source audit and `tests/test-superpowers-adapter-contract.sh`.
- `speckit.converge`, `bug.fix`, and preset-replaced command templates are not guarded (spec Out of Scope).
