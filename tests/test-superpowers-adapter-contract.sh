#!/usr/bin/env bash
# Validate the Spec Kit checkbox -> Superpowers 7.0.2 heading adapter contract.
# The bridge keeps this adapter ephemeral; this test exercises its required
# mapping without creating a tracked runtime surface.
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
# Use a stable fixture so this contract test remains meaningful after the
# current feature's tasks.md reaches its terminal all-checked state.
TASKS="$REPO_ROOT/tests/fixtures/tasks-with-pending.md"
CODEX_SKILL="$REPO_ROOT/.agents/skills/speckit-superpowers-bridge/SKILL.md"
CLAUDE_SKILL="$REPO_ROOT/.claude/skills/speckit-superpowers-bridge/SKILL.md"
EXECUTE_MD="$REPO_ROOT/.specify/extensions/speckit-superpowers-bridge/commands/speckit.speckit-superpowers-bridge.execute.md"

[ -f "$TASKS" ] || { echo "FAIL: missing feature tasks.md" >&2; exit 1; }
for f in "$CODEX_SKILL" "$CLAUDE_SKILL" "$EXECUTE_MD"; do
    grep -q '### Task N: T###' "$f" || { echo "FAIL: missing Task N adapter heading contract in $f" >&2; exit 1; }
    grep -q '### Task 17: T017' "$f" || { echo "FAIL: missing task-ID-derived numbering contract in $f" >&2; exit 1; }
    grep -q 'stable repository/feature-derived' "$f" || { echo "FAIL: missing stable adapter path contract in $f" >&2; exit 1; }
    grep -q 'Superpowers 7.0.2' "$f" || { echo "FAIL: missing Superpowers 7.0.2 baseline in $f" >&2; exit 1; }
    if grep -q 'Superpowers 6\.4\.2' "$f"; then
        echo "FAIL: stale Superpowers 6.4.2 adapter wording in $f" >&2; exit 1
    fi
done

python3 - "$TASKS" <<'PY'
from pathlib import Path
import re
import sys

UNCHECKED = re.compile(r"^- \[ \] (T(\d+))\b")
CHECKED = re.compile(r"^- \[x\] T\d+\b", re.I)
# Same deferred-section rule as the bridge pending-task counter.
DEFERRED_HEADER = re.compile(
    r"^#+\s+.*\b(deferred|optional|out of scope|won.?t do|future|wontfix|backlog)\b", re.I)


def executable(lines):
    """Unchecked task lines outside deferred sections, in file order."""
    out, deferred = [], False
    for line in lines:
        if re.match(r"^#+\s+", line):
            deferred = bool(DEFERRED_HEADER.match(line))
        elif not deferred and UNCHECKED.match(line):
            out.append(line)
    return out


def build_adapter(lines):
    adapter = []
    for line in executable(lines):
        m = UNCHECKED.match(line)
        adapter.extend([f"### Task {int(m.group(2))}: {m.group(1)}", line, ""])
    return "\n".join(adapter)


def headings(text):
    # Superpowers 7.0.2 task-brief: an English `Task` heading followed by an
    # alphanumeric, optionally dot-separated ID that contains a digit.
    found = []
    for line in text.splitlines():
        m = re.match(r"^#+[ \t]+Task[ \t]+([A-Za-z0-9]+(?:\.[A-Za-z0-9]+)*)", line)
        if m and re.search(r"[0-9]", m.group(1)):
            task_id = re.match(r"\s*:\s*(T\d+)\b", line[m.end():]).group(1)
            found.append((m.group(1), task_id))
    return found


tasks = Path(sys.argv[1]).read_text(encoding="utf-8").splitlines()
pending = executable(tasks)
excluded = [line for line in tasks if CHECKED.match(line) or (UNCHECKED.match(line) and line not in pending)]
assert len(pending) >= 2, "fixture must contain at least two executable canonical tasks"
assert excluded, "fixture must contain checked or deferred tasks"
assert all("TXXX" not in line for line in pending), "placeholder tasks must not enter adapter"

text = build_adapter(tasks)
mapped = headings(text)
assert [task_id for _, task_id in mapped] == [UNCHECKED.match(line).group(1) for line in pending], mapped
for number, task_id in mapped:
    assert number == str(int(task_id[1:])), (number, task_id)
assert len({number for number, _ in mapped}) == len(mapped), "adapter task numbers must be unique"
for line in pending:
    assert text.count(line) == 1, line
for line in excluded:
    assert line not in text, line

# Resume: after the first task is checked off in tasks.md, the regenerated
# adapter must keep the same number for every remaining task, so a leftover
# `Task <N>: complete` ledger line can never point at a different Spec Kit task.
first_id = UNCHECKED.match(pending[0]).group(1)
resumed = [line.replace("- [ ] ", "- [x] ", 1) if line == pending[0] else line for line in tasks]
before = {task_id: number for number, task_id in mapped}
after = {task_id: number for number, task_id in headings(build_adapter(resumed))}
assert after == {k: v for k, v in before.items() if k != first_id}, (before, after)

print(f"superpowers-adapter-contract-tests-ok ({len(mapped)} mapped tasks)")
PY
