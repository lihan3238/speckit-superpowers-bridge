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
| Native Windows PowerShell gate | PASS | Windows PowerShell `5.1.26100` (called through WSL interop on a `git archive` export under `%TEMP%`): `tests/test-release-powershell.ps1` → `release-powershell-tests-ok` including the #20–#22 cases; `validate-release-readiness.ps1 -Version 1.4.0` with and without `-PackageZip` → `Release readiness OK for version 1.4.0.`; `test-validate-release-readiness.ps1` → `validate-release-readiness-tests-ok`. `PSModulePath` was reset to the Windows PowerShell defaults because this machine lists PowerShell 7 module folders first, which breaks 5.1 module autoload |

## Pre-release sandbox (local v1.4.0 package)

The first candidate package was rebuilt after review found that the PowerShell guard ignored `-TargetFeatureDirectory` and that rule 1 denied `speckit.implement` for an archived handoff. Both are fixed with regressions in `tests/test-guard-hardcoded-rules.sh` and `tests/test-release-powershell.ps1`. The new PowerShell smoke fails on the first candidate's guard and on the v1.3.0 guard. The rows below use the final candidate unless they say otherwise.

| Sandbox | Integration | Result | Evidence |
|---|---|---|---|
| `../test_specify_superpower/v1-4-0-prerelease-claude-20261202T023745Z` | Claude Code, `sh` | PASS | Spec Kit 1.4.6 init; `--dev` install of the extracted ZIP; 3 commands / 6 hooks; 24 PASS checks covering #19–#22 (explicit targets checked after archive), the archived and `blocked` implement allowances, readiness (`Agents: ready`), and the overlay resolving `implement: project:speckit-superpowers-bridge` |
| `../test_specify_superpower/v1-4-0-prerelease-codex-20261202T023745Z` | Codex, `sh` | PASS | Same cycle with the Codex integration; bridge skills generated under `.agents/skills/` |
| `%TEMP%\test_specify_superpower\v1-4-0-windows-prerelease-20261202T023749Z` (log: `../test_specify_superpower/v1-4-0-prerelease-windows-20261202T023745Z.log`) | Claude Code, `ps` | PASS | Spec Kit 1.4.6 (WSL CLI) init on a native C: path; 3 commands / 6 hooks; native Windows PowerShell 5.1 drove the same cycle (`Script flavor: ps`), including relative and absolute `-TargetFeatureDirectory` after archive |
| Live Claude Code `2.1.334` | Claude Code | PASS | In the final-candidate Claude sandbox, `claude -p` invoked `/speckit-speckit-superpowers-bridge-guard`; exit 1 with the `ready` deny reason; event logged with actor `claude` |
| Live Codex CLI `0.172.0` | Codex | PASS (first candidate) | In `../test_specify_superpower/v1-4-0-prerelease-codex-20261202T022152Z`, `codex exec` invoked `$speckit-speckit-superpowers-bridge-guard`; exit 1 with the `ready` deny reason; event logged with actor `codex`. The review fixes do not change this path: the handoff names a feature. A rerun on the final candidate with Codex `0.173.0` (auto-updated during the session) stalled at `Reconnecting... 2/5` before any tool call |

## Published artifact verification

| Platform | Spec Kit | Artifact | Status | Evidence |
|---|---:|---|---|---|
| WSL2 Linux bash | 1.4.6 | v1.4.0 public ZIP | PASS | Fresh sibling sandboxes `../test_specify_superpower/v1-4-0-linux-claude-20261202T030215Z` and `v1-4-0-linux-codex-20261202T030215Z` (logs alongside): `--from` install of the versioned URL, 3 commands / 6 hooks, 24 PASS checks each, `Agents: ready` |
| Windows PowerShell 5.1 | 1.4.6 | v1.4.0 public ZIP | PASS | `%TEMP%\test_specify_superpower\v1-4-0-windows-release-20261202T030229Z` (log: `../test_specify_superpower/v1-4-0-windows-20261202T030215Z.log`): `--script ps` project, native Windows PowerShell 5.1 cycle, overlay resolution; plus GitHub Actions Windows gate job `143181111923` |
| macOS bash | n/a | v1.4.0 tag | PASS | GitHub Actions macOS gate job `143181111117`: full bash suite and portability regression; no local native macOS sandbox claim |
| Upgrade from v1.3.0 | 1.4.6 | v1.3.0 → v1.4.0 public ZIPs | PASS | `../test_specify_superpower/v1-4-0-upgrade-from-1-3-0-20261202T030915Z`: plain `add --from` refuses an installed extension and `extension update` skips community sources; `specify extension add speckit-superpowers-bridge --force --from <v1.4.0 URL>` registers all 6 hooks including `before_constitution`, keeps the `ready` handoff, installs the overlay file, and the guard denies `speckit.implement` |
| Live Codex CLI `0.173.0` | 1.4.6 | v1.4.0 public ZIP | PASS (tool call) | In the public Codex sandbox, `codex exec` invoked `$speckit-speckit-superpowers-bridge-guard` and ran the guard: exit 1 with the `ready` deny reason, event logged with actor `codex`. The session then stalled reconnecting to the model API before writing its final reply and hit the 300 s timeout |

## Release artifact

- Tag: [`v1.4.0`](https://github.com/lihan3238/speckit-superpowers-bridge/releases/tag/v1.4.0) at commit `2f0b3809660946ccbc845ee1709201c708f01db4` (PR #23, rebase-merged)
- Workflow: [`46799236300`](https://github.com/lihan3238/speckit-superpowers-bridge/actions/runs/46799236300): Linux `143181114710`, Windows `143181111923`, macOS `143181111117`, and publish `143181448647` jobs PASS
- Versioned URL: `https://github.com/lihan3238/speckit-superpowers-bridge/releases/download/v1.4.0/speckit-superpowers-bridge-v1.4.0.zip`
- Stable-alias URL: `https://github.com/lihan3238/speckit-superpowers-bridge/releases/latest/download/speckit-superpowers-bridge.zip`
- Both assets: 87,922 bytes; SHA256 `a0d31fd8aca13d6eb476567780e372c57091053607838dbd82782e70a5092420`, identical to the local deterministic candidate build tested in the pre-release sandboxes

## Issues and upstream submission

- Issues #19–#22 were closed by PR #23 and each received a comment describing the fix and the `--force` upgrade path.
- Upstream catalog update: [github/spec-kit#5664](https://github.com/github/spec-kit/issues/5664), filed from `marketplace/extension-submission-body.md` with the pinned v1.4.0 URL and `sha256`.

## Final compatibility review

- Spec Kit CLI `1.4.6`; tracked `git` 1.0.9 and `agent-context` 1.0.3 sources.
- Superpowers `7.0.2`; all bridge-invoked skill identifiers exist; the ID-numbered `Task N` adapter is covered by `tests/test-superpowers-adapter-contract.sh`. No Superpowers plugin is installed locally, so no live Superpowers execution was run.
- Codex CLI auto-updated from `0.172.0` to `0.173.0` during verification; both versions invoked the generated guard skill.
- Preserved invariants: 3 commands, handoff v1, actor semantics, stable-alias URL, and the `>=0.8.10` runtime floor. Changed on purpose: 6 registered hooks and the `ready` implement denial.

## Known Blockers and Deferrals

- No live Superpowers execution was run; Superpowers 7.0.2 compatibility rests on the source audit and `tests/test-superpowers-adapter-contract.sh`.
- `speckit.converge`, `bug.fix`, and preset-replaced command templates are not guarded (spec Out of Scope).
