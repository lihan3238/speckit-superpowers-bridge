#!/usr/bin/env bash
# Regressions for GitHub issues #19, #20, and #22 (bash flavor):
#   #19: the guard rule for speckit.constitution must be reachable from a
#        registered before_constitution hook.
#   #20: a new `ready` handoff resolves the active feature from
#        .specify/feature.json, not from a prior handoff's feature_directory.
#   #22: the guard uses absolute feature directories as-is.
# Runs in a throwaway project so the source repository's handoff is untouched.

set -euo pipefail

fail() {
    printf 'FAIL: %s\n' "$1" >&2
    exit 1
}

command -v git >/dev/null 2>&1 || fail "git is required"
command -v jq >/dev/null 2>&1 || fail "jq is required"

REPO_ROOT="$(git rev-parse --show-toplevel)"
BRIDGE_SOURCE="$REPO_ROOT/.specify/extensions/speckit-superpowers-bridge"

# --- #19: every guard rule keyed on a core command has a hook that runs it ---
for manifest in "$BRIDGE_SOURCE/extension.yml" "$REPO_ROOT/extension.yml"; do
    for hook in before_constitution before_implement; do
        awk -v hook="  $hook:" '
            $0 == hook { found = 1; next }
            found && /^  [a-z_]+:/ { exit }
            found && /command: speckit\.speckit-superpowers-bridge\.guard/ { ok = 1 }
            END { exit ok ? 0 : 1 }
        ' "$manifest" || fail "$manifest: $hook does not run speckit.speckit-superpowers-bridge.guard"
    done
done

TEMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/bridge-feature-resolution-XXXXXX")"
cleanup() { rm -rf "$TEMP_ROOT"; }
trap cleanup EXIT INT TERM

PROJECT="$TEMP_ROOT/project"
OUTSIDE="$TEMP_ROOT/outside/003-outside"
mkdir -p "$PROJECT/.specify/extensions" "$PROJECT/.specify/memory" \
    "$PROJECT/specs/001-a" "$PROJECT/specs/002-b" "$OUTSIDE"
cp -a "$BRIDGE_SOURCE" "$PROJECT/.specify/extensions/"
git -C "$PROJECT" init -q
PROJECT="$(cd "$PROJECT" && pwd -P)"
OUTSIDE="$(cd "$OUTSIDE" && pwd -P)"

printf '# Constitution\n' > "$PROJECT/.specify/memory/constitution.md"
for dir in "$PROJECT/specs/001-a" "$PROJECT/specs/002-b" "$OUTSIDE"; do
    for artifact in spec.md plan.md tasks.md; do
        printf '# %s\n' "$artifact" > "$dir/$artifact"
    done
done

SCRIPTS="$PROJECT/.specify/extensions/speckit-superpowers-bridge/scripts/bash"
HANDOFF="$PROJECT/.specify/superpowers-handoff.json"
FEATURE_JSON="$PROJECT/.specify/feature.json"

run_update() { (cd "$PROJECT" && bash "$SCRIPTS/update-handoff.sh" "$@") >/dev/null; }
handoff_dir() { jq -r '.feature_directory' "$HANDOFF"; }

GUARD_EXIT=0
run_guard() {
    GUARD_EXIT=0
    (cd "$PROJECT" && bash "$SCRIPTS/guard-command.sh" --actor claude "$@") >/dev/null 2>&1 || GUARD_EXIT=$?
}

# --- #20: feature resolution order -----------------------------------------
run_update --status ready --feature-directory specs/001-a --actor claude
run_update --status complete --actor claude
printf '{"feature_directory":"specs/002-b"}\n' > "$FEATURE_JSON"

run_update --status ready --actor claude
[ "$(handoff_dir)" = "specs/002-b" ] \
    || fail "#20: ready handoff kept prior feature $(handoff_dir) instead of feature.json specs/002-b"

# Later transitions keep the handoff's own feature even if feature.json moves on.
printf '{"feature_directory":"specs/001-a"}\n' > "$FEATURE_JSON"
run_update --status executing --actor claude
[ "$(handoff_dir)" = "specs/002-b" ] \
    || fail "#20: executing transition switched away from the handoff feature to $(handoff_dir)"

# Without a usable feature.json, ready falls back to the prior handoff.
rm -f "$FEATURE_JSON"
run_update --status ready --actor claude
[ "$(handoff_dir)" = "specs/002-b" ] \
    || fail "#20: ready without feature.json did not fall back to the prior handoff"
printf 'not json\n' > "$FEATURE_JSON"
run_update --status ready --actor claude
[ "$(handoff_dir)" = "specs/002-b" ] \
    || fail "#20: malformed feature.json was not ignored"
rm -f "$FEATURE_JSON"

# --- #22: absolute feature directories in the guard -------------------------
run_guard --action superpowers:writing-plans --target-feature-directory specs/001-a
[ "$GUARD_EXIT" -eq 1 ] || fail "#22: relative target with spec+plan should deny (got $GUARD_EXIT)"

run_guard --action superpowers:writing-plans --target-feature-directory "$PROJECT/specs/001-a"
[ "$GUARD_EXIT" -eq 1 ] || fail "#22: absolute in-repo target with spec+plan should deny (got $GUARD_EXIT)"

run_update --status ready --feature-directory "$OUTSIDE" --actor claude
[ "$(handoff_dir)" = "$OUTSIDE" ] || fail "#22: outside feature directory was not stored absolute"
for action in superpowers:writing-plans superpowers:brainstorming; do
    run_guard --action "$action"
    [ "$GUARD_EXIT" -eq 1 ] || fail "#22: $action should deny for absolute handoff feature (got $GUARD_EXIT)"
done

rm -f "$OUTSIDE/plan.md"
run_guard --action superpowers:writing-plans
[ "$GUARD_EXIT" -eq 0 ] || fail "#22: writing-plans should be allowed when plan.md is absent (got $GUARD_EXIT)"

printf 'feature-directory-resolution-tests-ok (bash)\n'
