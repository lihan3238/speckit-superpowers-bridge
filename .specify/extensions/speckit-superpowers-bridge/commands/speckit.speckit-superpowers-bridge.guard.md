---
description: "Guard Spec Kit and Superpowers commands from crossing bridge ownership boundaries"
---

# Superpowers Bridge Guard

Block commands that would overlap Spec Kit / Superpowers responsibilities. The guard reads `.specify/superpowers-handoff.json` and (when needed) the active feature directory, then evaluates a small fixed rule set.

## Rules (hardcoded; see `scripts/powershell/guard-command.ps1` and `scripts/bash/guard-command.sh`)

The guard evaluates these 5 rules in order; the first match wins:

1. **Deny** `speckit.implement` when handoff status is `ready` or `executing` and the handoff names a feature directory (an archived handoff names none): the handed-off feature is implemented through the bridge (`/speckit-superpowers-bridge` on Claude Code, `$speckit-superpowers-bridge` on Codex). To implement a feature with core `speckit.implement` instead, mark its handoff `blocked` first.
2. **Deny** `superpowers:writing-plans` or `superpowers:brainstorming` when the checked feature directory (the target directory when one is passed, otherwise the handoff's feature) has both `spec.md` AND `plan.md`. Absolute feature directories (for example, features outside the repository) are used as-is.
3. **Deny** `speckit.constitution` when handoff status is `executing` (set the handoff to `blocked` first to repair the constitution).
4. **Allow** any other `speckit.*` action — design and clarification commands are always permitted.
5. **Default allow** for anything not matched above.

There is no disposition matrix and no JSON config; adding a rule is a one-line `if`/`elseif` edit. Every allow / deny decision is appended to `.specify/bridge-events.jsonl`.

## Execution

Map the triggering hook or requested skill to an action and run the platform flavor selected by `.specify/init-options.json.script`.

| Triggering hook | Action |
|---|---|
| `before_constitution` | `speckit.constitution` |
| `before_clarify` | `speckit.clarify` |
| `before_plan` | `speckit.plan` |
| `before_tasks` | `speckit.tasks` |
| `before_implement` | `speckit.implement` |

A requested Superpowers skill maps to its skill ID, for example `superpowers:writing-plans`.

```powershell
.\.specify\extensions\speckit-superpowers-bridge\scripts\powershell\guard-command.ps1 -Action <action> -Actor <codex|claude|unknown>
```

```bash
bash .specify/extensions/speckit-superpowers-bridge/scripts/bash/guard-command.sh --action <action> --actor <codex|claude|unknown>
```

Exit codes: `0` = allow, non-zero = deny (the reason is printed to stdout and recorded in `bridge-events.jsonl`).

## Examples

```powershell
# Denied while the handoff is ready or executing
.\.specify\extensions\speckit-superpowers-bridge\scripts\powershell\guard-command.ps1 -Action speckit.implement -Actor claude

# Allowed (Spec Kit design surface is always allowed)
.\.specify\extensions\speckit-superpowers-bridge\scripts\powershell\guard-command.ps1 -Action speckit.tasks -Actor codex

# Denied when an active feature has spec.md + plan.md
.\.specify\extensions\speckit-superpowers-bridge\scripts\powershell\guard-command.ps1 -Action "superpowers:writing-plans" -Actor claude
```
