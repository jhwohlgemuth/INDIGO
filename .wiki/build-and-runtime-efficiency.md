---
type: Plan
title: Verify hosted PR supersession cancellation
description: Complete hosted evidence for PR-only cancellation while preserving push and manual-dispatch runs.
created: "2026-10-22"
updated: "2026-12-22"
difficulty: medium
impact: medium
package: [indigo]
tags: [build-and-runtime-efficiency, runtime-ci, os:linux]
status: blocked
execution: phased
phase_budget_hours: 5
---

# Verify hosted PR supersession cancellation

## Current evidence

Reviewed 2026-12-22 UTC against `fee79cc`, `.github/workflows/container.yml`, [durable performance measurements](../docs/performance.md), recent repository history, and the public GitHub Actions API. No product implementation changed after `f252803`. Scoped cache import/export and PR-only `cancel-in-progress` remain implemented. Successful hosted runs [41670715297](https://github.com/jhwohlgemuth/INDIGO/actions/runs/41670715297) and [41695970085](https://github.com/jhwohlgemuth/INDIGO/actions/runs/41695970085) establish historical cache reuse through an imported cache manifest and subsequent `CACHED` layers. The current public API returns no cancelled workflow run, so runtime cancellation remains unverified.

Authentication and repository admin/push permissions were verified in the prior review; the local GitHub credential is now expired and must be refreshed before dispatch. Cache implementation and measured build/idle improvements are complete and preserved in docs. The remaining outcome is observed cancellation behavior.

## Boundaries and decisions

Retain scoped cache reuse, PR-only supersession cancellation, and opt-in minimal services. Protect push/manual work using the existing workflow policy. Use an authorized test-owned PR and scope any needed repair as a separate bounded phase.

## Dependencies

EFF-03 needs refreshed GitHub authentication, an authorized test PR, and a run that remains active for a superseding push. Hosted scheduling and authorization remain external prerequisites.

## Acceptance criteria

A newer push to one active test PR cancels its superseded Container run. A push/manual run observed during the test remains unaffected. Durable evidence names commit SHAs, event types, concurrency groups, run URLs, and conclusions.

## Validation

Inspect paired PR runs and the protected control through GitHub records. Source settings alone do not establish runtime cancellation.

# Execution phases

## EFF-03 — Verify PR-only cancellation on hosted runs

- Status: blocked
- Budget: 5 active hours maximum
- Prerequisites: refreshed GitHub authentication; authorization to create or update a test-owned PR; hosted run and control run available for overlap
- Exact write set: test-owned PR branch and GitHub Actions runs for `jhwohlgemuth/INDIGO`; `docs/performance.md`
- Primary integration lock: ci-workflow
- Outcome: Record superseded-PR cancellation and unaffected push/manual work using the implemented concurrency policy.
- Focused validation: Push twice to the same test PR while the first Container run is active. Inspect event/commit/group identities and conclusions, and verify the protected control continues. Scope any newly discovered workflow repair independently.
- Handoff: Preserve observed run links in docs. Remove this phase and retire the plan once its remaining acceptance criteria pass.
