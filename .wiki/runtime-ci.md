---
type: Plan
title: Test model serving before releasing images
description: Publish the manual CPU model-serving acceptance result with explicit GPU coverage status.
created: "2026-10-22"
updated: "2026-12-22"
difficulty: medium
impact: high
package: [indigo]
tags: [runtime-ci, arm64, os:linux, os:windows]
status: blocked
execution: phased
phase_budget_hours: 5
---

# Test model serving before releasing images

## Current evidence

Reviewed 2026-12-22 UTC against `fee79cc`, current workflows/scripts, durable evidence, recent history, and the public GitHub Actions API. No product implementation changed after `f252803`. `.github/workflows/inference.yml` and `scripts/inference-smoke.sh` remain committed. The workflow selects a Linux ARM64 self-hosted runner labeled `indigo-inference` and hard-coded approved fixture paths. The public API reports zero inference workflow runs; the last authenticated review reported zero registered repository runners, and the expired local GitHub credential prevented refreshing that private inventory. Direct Dante CPU/GPU and Windows CUDA results remain recorded in [platform evidence](../docs/platform-support.md) and [CPU fixture evidence](../docs/inference-validation.md).

## Boundaries and decisions

Retain cheap shell/config validation in Container CI and the separate manually dispatched CPU model-serving workflow. Label evidence with its observed backend. Record unexpected build/runtime failures as new bounded repair phases.

## Dependencies

TST-03 needs runner registration, Docker, and the approved model at the workflow-selected path.

## Acceptance criteria

- The manual inference job succeeds and publishes model hash, CPU backend, host, image ID, completion, and GPU coverage status.

## Validation

The manual job must serve the approved fixture through its router and publish the summary. Preserve test-owned state and durable result links.

# Execution phases

## TST-03 — Run the explicit model-serving acceptance job

- Status: blocked
- Budget: 5 active hours maximum
- Prerequisites: register a Linux ARM64 runner with Docker, the `indigo-inference` label, and read access to the approved fixture at the workflow-selected path
- Exact write set: runner registration and manual inference workflow dispatch for `jhwohlgemuth/INDIGO`; `docs/inference-validation.md`
- Primary integration lock: inference-validation
- Outcome: Publish a successful manual CPU model completion with model hash, backend, host, image ID, response, and GPU coverage status.
- Focused validation: Dispatch the `20b` choice and verify the summary against the approved artifact and actual completion.
- Handoff: Preserve the job URL/summary. Remove this phase when the manual job passes and retire the plan after all remaining acceptance criteria pass.
