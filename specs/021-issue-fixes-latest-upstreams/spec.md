# Feature Specification: Issue Fixes and Latest Upstream Alignment

**Feature Branch**: `021-issue-fixes-latest-upstreams`

**Created**: 2026-12-02

**Status**: Implemented

**Input**: User description: "处理 https://github.com/lihan3238/speckit-superpowers-bridge/issues 并适配更新最新版的 superpowers 和 speckit" (handle the open issues and adapt to the latest Superpowers and Spec Kit releases).

## Context

Four open issues (#19–#22, reported against v1.3.0 on Spec Kit 1.2.2) describe guard and handoff defects. Since v1.3.0, Spec Kit advanced from 1.0.12 to 1.4.6 and Superpowers from 6.4.2 to 7.0.2. The maintainer chose to deny `speckit.implement` for `ready` handoffs, to ship a workflow overlay, and to publish v1.4.0.

## User Scenarios & Testing

### User Story 1 - Guard rules are enforced where documented (Priority: P1)

As a bridge user, I want every documented guard rule to run from a registered hook, and I want a handed-off feature to be implemented only through the bridge, so that Spec Kit cannot silently bypass Superpowers.

**Independent Test**: In a fresh project, `before_constitution` runs the guard; `speckit.implement` is denied for `ready` and `executing` handoffs and allowed for `blocked`, `complete`, or no handoff; the bundled `speckit` workflow resolves its implement step to the bridge once the overlay is added.

**Acceptance Scenarios**:

1. **Given** an `executing` handoff, **When** `/speckit-constitution` fires `before_constitution`, **Then** the guard denies `speckit.constitution` and logs the decision (#19).
2. **Given** a `ready` handoff after `/speckit-tasks`, **When** `/speckit-implement` fires `before_implement`, **Then** the guard denies it and names the bridge as the implementation path (#21).
3. **Given** the overlay is added, **When** Spec Kit resolves the `speckit` workflow, **Then** its implement step comes from the bridge overlay and runs `speckit.speckit-superpowers-bridge.execute` (#21).

### User Story 2 - The handoff and guard resolve the right feature (Priority: P1)

As a bridge user, I want a new `ready` handoff to point at the active feature and both guards to accept absolute feature directories, so that the bridge never executes or protects the wrong feature.

**Independent Test**: With a prior handoff for feature A and `.specify/feature.json` naming feature B, `update-handoff --status ready` writes B; absolute in-repo and out-of-repo feature directories make the planning rule deny; PowerShell keeps sibling directories absolute.

**Acceptance Scenarios**:

1. **Given** a prior handoff for `specs/001-a` and `feature.json` naming `specs/002-b`, **When** a `ready` handoff is written without a feature directory, **Then** it names `specs/002-b` (#20).
2. **Given** a handoff whose `feature_directory` is absolute, **When** `superpowers:writing-plans` is checked, **Then** the guard denies it if the feature has `spec.md` and `plan.md` (#22).
3. **Given** repository root `C:\work\repo` and feature `C:\work\repo-extra\specs\001`, **When** PowerShell writes the handoff, **Then** the stored path stays absolute (#22).

### User Story 3 - Current upstream baselines (Priority: P1)

As a maintainer, I want the bridge audited against Spec Kit 1.4.6 and Superpowers 7.0.2 and published as v1.4.0, so that users get a verified release for current upstream versions.

**Independent Test**: The manifest passes the Spec Kit 1.4.6 validator and installs with 3 commands and 6 hooks; every invoked Superpowers skill exists at 7.0.2 and the adapter contract test passes; release gates and the sibling sandbox pass.

## Requirements

### Functional Requirements

- **FR-001**: The manifest MUST register `speckit.speckit-superpowers-bridge.guard` on `before_constitution`; the root and nested manifests stay byte-identical.
- **FR-002**: Both guard flavors MUST deny `speckit.implement` while the handoff status is `ready` or `executing` for a feature, and allow it for `blocked`, `complete`, archived (no feature directory), or no handoff.
- **FR-003**: The extension MUST ship a Spec Kit workflow overlay that replaces the bundled `speckit` workflow's `implement` step with the bridge execute command, and the README MUST document how to add it.
- **FR-004**: Without an explicit feature directory, a `ready` write MUST resolve the feature from `.specify/feature.json` before the prior handoff; other statuses keep the prior handoff's feature. The handoff command MUST pass the feature directory explicitly.
- **FR-005**: Both guard flavors MUST apply the planning rule to an explicit target feature directory when one is passed, and both guards and the PowerShell state summary MUST use absolute feature directories as-is.
- **FR-006**: PowerShell `Convert-ToProjectPath` MUST relativize only paths equal to the repository root or under it at a directory-separator boundary.
- **FR-007**: The Superpowers adapter MUST number `### Task N: T###` headings from the Spec Kit task ID, and the bridge MUST NOT repeat review or branch finishing that `executing-plans` already ran.
- **FR-008**: Tracked Spec Kit sources and all release metadata MUST be refreshed to Spec Kit 1.4.6, Superpowers 7.0.2, and bridge v1.4.0, with the hook count updated to 6.

## Success Criteria

- **SC-001**: Each of #19–#22 has a regression test that fails on the v1.3.0 scripts and passes on v1.4.0.
- **SC-002**: `bash tests/run-all.sh` passes and ShellCheck reports no new findings.
- **SC-003**: Fresh Spec Kit 1.4.6 sandboxes for the Claude and Codex integrations install the bridge with 3 commands and 6 hooks and complete the guard/handoff/overlay cycle.
- **SC-004**: The tag-triggered Linux, Windows, and macOS release gates pass and the published ZIP installs from its public URL in the sibling sandbox.

## Out of Scope

- Guards for `speckit.converge`, `bug.fix`, or preset-replaced command templates (documented as limitations).
- Changing the handoff v1 schema, actor semantics, command count, or runtime floor.
- A standalone bridge workflow package or community workflow catalog entry.
