---
type: Plan
title: Verify hosted PR supersession cancellation
description: Complete hosted evidence for PR-only cancellation while preserving push and manual-dispatch runs.
created: "2026-11-29"
updated: "2026-11-29"
difficulty: medium
impact: medium
package: [indigo]
tags: [build-and-runtime-efficiency, runtime-ci, os:linux]
status: waiting-on-validation
execution: phased
phase_budget_hours: 5
---

# Verify hosted PR supersession cancellation

## Current evidence

Reviewed 2026-11-29 against `6814f0f`, `.github/workflows/container.yml`, [durable performance measurements](../docs/performance.md), and live GitHub records. Scoped cache import/export and PR-only `cancel-in-progress` are implemented. Successful hosted runs [41670715297](https://github.com/jhwohlgemuth/INDIGO/actions/runs/41670715297) and [41695970085](https://github.com/jhwohlgemuth/INDIGO/actions/runs/41695970085) establish historical cache reuse through an imported cache manifest and subsequent `CACHED` layers. The inspected API returned twelve PR runs and no cancelled result.

Authentication and repository admin/push permissions are verified. The latest Container run fails shell formatting before build, tracked by TST-04 in the [runtime plan](runtime-ci.md). Cache implementation and measured build/idle improvements are complete and preserved in docs. The remaining outcome is observed cancellation behavior.

## Boundaries and decisions

Retain scoped cache reuse, PR-only supersession cancellation, and opt-in minimal services. Protect push/manual work using the existing workflow policy. Use an authorized test-owned PR and scope any needed repair as a separate bounded phase.

## Dependencies

EFF-03 needs an authorized test PR and a run that remains active for a superseding push. TST-04 is the known shell-check repair before a build-reaching test. Hosted scheduling and authorization remain external prerequisites.

## Acceptance criteria

A newer push to one active test PR cancels its superseded Container run. A push/manual run observed during the test remains unaffected. Durable evidence names commit SHAs, event types, concurrency groups, run URLs, and conclusions.

## Validation

Inspect paired PR runs and the protected control through GitHub records. Source settings alone do not establish runtime cancellation.

# Execution phases

## EFF-03 — Verify PR-only cancellation on hosted runs

- Status: blocked
- Budget: 5 active hours maximum
- Prerequisites: TST-04; authorization to create or update a test-owned PR; hosted run and control run available for overlap
- Exact write set: test-owned PR branch and GitHub Actions runs for `jhwohlgemuth/INDIGO`; `docs/performance.md`
- Primary integration lock: ci-workflow
- Outcome: Record superseded-PR cancellation and unaffected push/manual work using the implemented concurrency policy.
- Focused validation: Push twice to the same test PR while the first Container run is active. Inspect event/commit/group identities and conclusions, and verify the protected control continues. Scope any newly discovered workflow repair independently.
- Handoff: Preserve observed run links in docs. Remove this phase and retire the plan once its remaining acceptance criteria pass.
