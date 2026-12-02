---
description: "Create or update the Superpowers implementation handoff state"
---

# Superpowers Handoff

Create `.specify/superpowers-handoff.json` so Spec Kit artifacts explicitly hand implementation to Superpowers.

## Behavior

1. Resolve the active feature directory from `.specify/feature.json` (its `feature_directory` value) and pass it explicitly to the script.
2. Verify the feature has `spec.md`, `plan.md`, and `tasks.md`.
3. Write `.specify/superpowers-handoff.json` with:
   - `feature_directory`
   - `source_of_truth`
   - `supersedes: ["speckit.implement"]`
   - `executor` (`"speckit"` while `ready`, `"superpowers"` once execution starts)
   - Superpowers capabilities for implementation discipline
   - `status`
   - `artifact_owner`
   - `review_only_agents`
4. Tell the implementation agent to invoke the bridge:
   - Codex: `$speckit-superpowers-bridge`
   - Claude Code: `/speckit-superpowers-bridge`

## Execution

Run this from the repository root. Use `.specify/init-options.json.script` to choose the flavor (`ps` => PowerShell, `sh` => bash).

```powershell
.\.specify\extensions\speckit-superpowers-bridge\scripts\powershell\update-handoff.ps1 -Status ready -FeatureDirectory <feature_directory from .specify/feature.json> -Actor <codex|claude>
```

```bash
bash .specify/extensions/speckit-superpowers-bridge/scripts/bash/update-handoff.sh --status ready --feature-directory <feature_directory from .specify/feature.json> --actor <codex|claude>
```

If the feature directory is omitted, a `ready` write still resolves it from
`.specify/feature.json` first and falls back to the prior handoff only when
`feature.json` is missing or has no `feature_directory`. Other statuses keep
the prior handoff's feature unless one is passed explicitly.

Actor resolution order is:

1. Explicit `-Actor <codex|claude|unknown>` / `--actor <codex|claude|unknown>`
2. Environment variable `SPECKIT_BRIDGE_ACTOR`
3. Deterministic fallback `unknown`

If required feature artifacts are missing, a `ready` write keeps `ready`, and the move to `executing` writes `blocked` instead. In either case, return to Spec Kit and regenerate or repair the missing artifacts before implementation.
