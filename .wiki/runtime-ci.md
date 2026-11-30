---
type: Plan
title: Test service behavior before releasing images
description: Restore current Linux CI validation and publish the manual CPU model-serving acceptance result with explicit GPU coverage status.
created: "2026-11-29"
updated: "2026-11-29"
difficulty: medium
impact: high
package: [indigo]
tags: [runtime-ci, arm64, os:linux, os:windows]
status: planned
execution: phased
phase_budget_hours: 5
---

# Test service behavior before releasing images

## Current evidence

Reviewed 2026-11-29 against `6814f0f`, current workflows/scripts, durable evidence, and live GitHub API/job logs. Verified that `.github/workflows/inference.yml` and `scripts/inference-smoke.sh` are committed. The workflow selects a Linux ARM64 self-hosted runner labeled `indigo-inference` and hard-coded approved fixture paths. The API reports zero registered repository runners and zero inference workflow runs. Direct Dante CPU/GPU and Windows CUDA results are recorded in [platform evidence](../docs/platform-support.md) and [CPU fixture evidence](../docs/inference-validation.md).

The [latest Container run](https://github.com/jhwohlgemuth/INDIGO/actions/runs/46318362329) passes Windows configuration but fails Linux `make check` on a shfmt difference in `rootfs/etc/services.d/openviking/run`, before image build. Job `141520450676` shows the heredoc-opening `if` needs `then` on that line. Current source matches the failing form. [Durable CI evidence](../docs/performance.md#hosted-ci-evidence-reviewed-2026-11-29) records the locator. Earlier hosted image/runtime passes establish historical behavior.

## Boundaries and decisions

Retain cheap shell/config validation in Container CI and the separate manually dispatched CPU model-serving workflow. Label evidence with its observed backend. Record unexpected build/runtime failures as new bounded repair phases.

## Dependencies

TST-04 can proceed using the CI-pinned formatting/lint tools. TST-03 needs runner registration, Docker, and the approved model at the workflow-selected path. The two phases have independent acceptance outcomes and separate write sets.

## Acceptance criteria

- The current revision passes Linux shell validation, image build, image contents smoke, startup/MCP checks, and shutdown in hosted Container CI.
- The manual inference job succeeds and publishes model hash, CPU backend, host, image ID, completion, and GPU coverage status.

## Validation

Use pinned CI tools for the targeted repair and inspect its hosted job. The manual job must serve the approved fixture through its router and publish the summary. Preserve test-owned state and durable result links.

# Execution phases

## TST-04 — Restore the Linux shell-check gate

- Status: ready
- Budget: 5 active hours maximum
- Prerequisites: CI-pinned shfmt 3.11.0 and repository shell validation tools
- Exact write set: `rootfs/etc/services.d/openviking/run`, `docs/performance.md`; Container workflow run for `jhwohlgemuth/INDIGO`
- Primary integration lock: openviking-startup
- Outcome: Apply the required heredoc layout and restore the Linux validation gate with the existing OpenViking authentication behavior.
- Focused validation: Pinned shfmt, `bash tests/openviking-auth.sh`, `make check`, `make lint`, then inspect a hosted Container run through build, image smoke, runtime smoke, and shutdown. Split any subsequent independent failure into a new repair phase.
- Handoff: Preserve the passing commit/run link. Remove this phase only after hosted acceptance passes.

## TST-03 — Run the explicit model-serving acceptance job

- Status: blocked
- Budget: 5 active hours maximum
- Prerequisites: register a Linux ARM64 runner with Docker, the `indigo-inference` label, and read access to the approved fixture at the workflow-selected path
- Exact write set: runner registration and manual inference workflow dispatch for `jhwohlgemuth/INDIGO`; `docs/inference-validation.md`
- Primary integration lock: inference-validation
- Outcome: Publish a successful manual CPU model completion with model hash, backend, host, image ID, response, and GPU coverage status.
- Focused validation: Dispatch the `20b` choice and verify the summary against the approved artifact and actual completion.
- Handoff: Preserve the job URL/summary. Remove this phase when the manual job passes and retire the plan after all remaining acceptance criteria pass.
