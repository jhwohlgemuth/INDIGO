# Parallel execution guide

This is a scheduling reference, not authorization to start agents or product changes. Schedule only phases whose prerequisites and validation resources are available. Hold one primary integration lock per phase and never overlap exact file write sets, even when primary locks differ. README, Dockerfile, Makefile, CI, and wiki reconciliation are common conflict surfaces. Serialize portfolio updates after each handoff.

## High impact implementation queue

Reviewed 2026-11-29 UTC. The [portfolio review](index.md) records evidence scope and blockers. Current hosted Linux CI fails shfmt before image build; TST-04 repairs that gate. The API reports zero registered runners and zero inference workflow runs. Historical cache reuse is verified, while EFF-03 retains cancellation validation. Host inventories remain unverified during this review.

1. Start TST-04 with the pinned formatting/lint tools. Run EFF-03 after that gate passes and test-PR authorization is available.
2. For one computer, run SGL-01 through SGL-03 on any accessible inference host. For three computers, start FLT-01 and reuse matching single-host evidence. FLT-02, FLT-03, and FLT-04 have independent host write sets. FLT-10 qualifies Vergil's larger model after its baseline. FLT-05 integrates the baseline endpoints; FLT-07 waits for the larger-model verdict.
3. Run TST-03 when a matching runner is registered and its fixture path is verified. Coordinate Docker/memory/GPU resources when CI shares an inference host.
4. Run UZU-01 when its Mac, checkpoint, and source/toolchain prerequisites are available.

Serialize overlapping exact writes even across distinct primary locks. SGL-01 through SGL-03 and fleet runtime phases share a selected inference host's service resources. FLT-03 and FLT-10 share Vergil. FLT-05/FLT-06 and FLT-01/SGL-02 share fleet or single-host documentation. FLT-06 and UZU-03 share Dockerfile/seeding surfaces. SGL-03, FLT-09, UZU-04/UZU-05 share README/platform documentation; portfolio reconciliation is serialized after each phase. TST-04 and EFF-03 both update durable CI evidence, so those document edits are serialized.

The next implementation handoff for each phase is its plan's `Outcome` and `Focused validation` pair. At completion, remove that phase, update the nearest index, network and this guide, and retain durable evidence in code, tests or user documentation.

| Plan and phase | Primary lock | Eligibility |
| --- | --- | --- |
| [TST-04](runtime-ci.md) | openviking-startup | Ready with pinned formatting/lint tools |
| [SGL-01](local-model-fleet.md) | single-host-runtime | Ready with access to any one inference host and a local baseline GGUF |
| [SGL-02](local-model-fleet.md) | single-host-model-selection | SGL-01, tool-capable model, and two suitable local artifacts |
| [SGL-03](local-model-fleet.md) | single-host-acceptance | SGL-02 and test-owned service maintenance window |
| [FLT-01](local-model-fleet.md) | fleet-inventory | Ready with host and model-root read access |
| [FLT-02](local-model-fleet.md) | fleet-dante | FLT-01 and chosen image available |
| [FLT-03](local-model-fleet.md) | fleet-vergil | FLT-01 and chosen image/model available |
| [FLT-10](local-model-fleet.md) | fleet-vergil | FLT-03, complete large-model artifact, and Vergil resource window |
| [FLT-04](local-model-fleet.md) | fleet-sparda | FLT-01 and chosen image/model available |
| [FLT-05](local-model-fleet.md) | fleet-gateway | All three host phases and pinned peer/private transport checks |
| [FLT-06](local-model-fleet.md) | router-config-seeding | FLT-05 and passing tool contract; serialize shared writes with Uzu |
| [FLT-07](local-model-fleet.md) | fleet-benchmarks | FLT-06, FLT-10, and all endpoints available |
| [FLT-08](local-model-fleet.md) | fleet-operations | FLT-07 and agreed maintenance window |
| [FLT-09](local-model-fleet.md) | planning-portfolio | FLT-08 and complete durable evidence |
| [TST-03](runtime-ci.md) | inference-validation | Blocked — zero registered runners; approved path must be readable |
| [UZU-01](uzu-support.md) | mac-inference-validation | Blocked — Mac availability, usable checkpoint, and source/toolchain access await qualification |
| [UZU-02](uzu-support.md) | mac-host-runtime | UZU-01 and recorded source/toolchain/checkpoint contract |
| [UZU-03](uzu-support.md) | router-config-seeding | UZU-02 |
| [UZU-04](uzu-support.md) | mac-mode-orchestration | UZU-03 |
| [UZU-05](uzu-support.md) | mac-inference-validation | UZU-04 and qualified Mac host/checkpoint |
| [EFF-03](build-and-runtime-efficiency.md) | ci-workflow | Blocked — TST-04, authorized test PR, and overlapping PR/control runs |
