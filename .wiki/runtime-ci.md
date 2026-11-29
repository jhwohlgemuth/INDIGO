---
type: Plan
title: Test service behavior before releasing images
description: CI detects startup, seeding, disabled-service and shutdown regressions; a scheduled or manually triggered model test verifies a real completion without claiming GPU coverage from CPU checks.
difficulty: medium
impact: high
package: [indigo]
tags: [runtime-ci, project-review]
status: waiting-on-validation
execution: phased
phase_budget_hours: 5
---

# Test service behavior before releasing images

## Current evidence

Rechecked 2026-11-29. The [published workflow](https://github.com/jhwohlgemuth/INDIGO/actions/runs/41264230496) at `75c4d64` passes Windows configuration and the complete Linux validation job. The local pinned code-server overlay passes ARM64 runtime smoke. The user approved two Dante GGUF files as model fixtures. The new manual CPU workflow and smoke script are in the worktree; a direct Dante run of the script verified the 20B SHA-256 and returned a routed `READY` completion on CPU image `sha256:1a2428f433787719b062e5d369a5c2cd4a64962e6ea1c2f7aa4086cd9aa82f88`. [Durable evidence](../docs/inference-validation.md) records host, backend, model hash, and GPU status. The workflow itself has not run: no GitHub Actions runner process was observed on Dante, its registration state was not verified through GitHub, and these local changes are not available to GitHub yet.

## Boundaries and decisions

Keep cheap shell/config tests on every PR; install their lint tools in CI. Verify the CPU boot integration path in the existing image workflow and add a separate manually triggered real-model job. Keep the CPU workflow's GPU coverage marked unverified; the separate native GB10 result is recorded in `docs/platform-support.md`.

## Dependencies

Phase prerequisites below are the authoritative blockers. Shared integration locks serialize edits but do not create feature dependencies. Every implementation phase also requires its listed validation tools and disposable fixtures to be available before starting; download and queue time are external waiting.

## Acceptance criteria

CI detects startup, seeding, disabled-service and shutdown regressions; a scheduled or manually triggered model test verifies a real completion without claiming GPU coverage from CPU checks.

## Validation

Use the focused checks in each phase. Keep fixtures disposable, preserve user state, and record hardware/model/image identity for runtime evidence. If a result cannot be verified, retain the phase and name the missing evidence. No phase may grow beyond five active hours.

# Execution phases

## TST-03 — Run the explicit model-serving acceptance job

- Status: blocked
- Budget: 5 active hours maximum
- Prerequisites: land the current workflow and script changes; register an ARM64 GitHub Actions runner with Docker and the `indigo-inference` label on a host that can read the approved Dante fixture
- Exact write set: GitHub Actions runner registration and manual workflow dispatch for `jhwohlgemuth/INDIGO` (external system)
- Primary integration lock: inference-validation
- Outcome: Publish a successful manual GitHub Actions run for a real CPU model completion with model hash, backend, host and result; report that this CPU job does not cover GPU inference.
- Focused validation: Dispatch the `20b` workflow choice on the matching runner; verify its step summary reports the approved hash, CPU backend, completion text, image ID, and GPU status.
- Handoff: The direct Dante script run passed; the pending action is runner registration followed by a workflow dispatch after the worktree changes land. If the job fails, record its exact result and bound any repair separately. Remove this phase and retire the plan only after the manual job passes.

