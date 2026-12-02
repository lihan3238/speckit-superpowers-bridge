# Tasks: Issue Fixes and Latest Upstream Alignment

**Input**: Design documents from `/specs/021-issue-fixes-latest-upstreams/`

**Prerequisites**: spec.md, plan.md, research.md

## Phase 1: Setup and audit

- [x] T001 Record Spec Kit v1.4.6 and Superpowers v7.0.2 tags and local tool versions in `specs/021-issue-fixes-latest-upstreams/research.md`
- [x] T002 [P] Audit Spec Kit v1.0.12 → v1.4.6 hook, manifest, workflow, template, and catalog changes (research R2, R4)
- [x] T003 [P] Audit Superpowers v6.4.2 → v7.0.2 skill identifiers and `executing-plans` / `task-brief` contract (research R6)
- [x] T004 Install Spec Kit CLI 1.4.6 and refresh `.specify/extensions/git/`, `.specify/extensions/agent-context/`, and `.specify/.gitignore` from a fresh 1.4.6 bootstrap

## Phase 2: User Story 1 - Guard rules are enforced (Priority: P1)

- [x] T005 [US1] Register the guard on `before_constitution` in `.specify/extensions/speckit-superpowers-bridge/extension.yml`, copy it to `extension.yml`, and add the entry to `.specify/extensions.yml` (#19)
- [x] T006 [US1] Deny `speckit.implement` for `ready` and `executing` handoffs in `scripts/bash/guard-command.sh` and `scripts/powershell/guard-command.ps1` (#21)
- [x] T007 [US1] Add `workflows/speckit-superpowers-bridge-overlay.yml` and package it in both ZIP builders and `tests/test-release-package.sh` (#21)
- [x] T008 [US1] Extend `tests/test-guard-hardcoded-rules.sh` and `tests/test-release-powershell.ps1` with the `ready` denial and the `blocked`/`complete` opt-out

## Phase 3: User Story 2 - Feature resolution (Priority: P1)

- [x] T009 [US2] Resolve `ready` handoffs from `.specify/feature.json` first in `update-handoff.sh` and `update-handoff.ps1`, and pass the feature directory explicitly in the handoff command (#20)
- [x] T010 [US2] Use absolute feature directories as-is in both guards and in `bridge-state.ps1` (#22)
- [x] T011 [US2] Relativize PowerShell paths only at a directory-separator boundary in `update-handoff.ps1` (#22)
- [x] T012 [US2] Add `tests/test-feature-directory-resolution.sh` and PowerShell smoke cases; confirm each bash case fails on the v1.3.0 scripts

## Phase 4: User Story 3 - Upstream alignment and release (Priority: P1)

- [x] T013 [US3] Update the adapter contract to Superpowers 7.0.2 in both `SKILL.md` peers and the execute command: ID-derived task numbers, working-tree requirement, no repeated review or finishing
- [x] T014 [US3] Update `tests/test-superpowers-adapter-contract.sh` for ID-derived numbering, deferred-task exclusion, and stable numbering on resume
- [x] T015 [US3] Update the guard command, `AGENTS.md`, both READMEs, and `CHANGELOG.md`
- [x] T016 [US3] Bump release metadata to v1.4.0 and the hook count to 6, including `validate-release-readiness.ps1` and its self-test fixtures
- [x] T017 [US3] Run `bash tests/run-all.sh`, ShellCheck, and the emulated readiness checks
- [x] T018 [US3] Run pre-release sandbox cycles for the Claude and Codex integrations, plus live Codex and Claude Code guard-skill runs
- [ ] T019 [US3] Open the pull request, merge it, and push tag `v1.4.0`; confirm the Linux, Windows, macOS, and publish jobs pass
- [ ] T020 [US3] Install the published ZIP from its public URL in `../test_specify_superpower`, record the artifact SHA-256 and workflow evidence in `verification.md` and the submission body
- [ ] T021 [US3] Reply on and close issues #19–#22 and file the upstream Extension Submission issue
