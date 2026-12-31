# Parallel execution guide

This is a scheduling reference, not authorization to start agents or product changes. Schedule only phases whose prerequisites and validation resources are available. Hold one primary integration lock per phase and never overlap exact file write sets, even when primary locks differ. README, Dockerfile, Makefile, CI, and wiki reconciliation are common conflict surfaces. Serialize portfolio updates after each handoff.

## High impact implementation queue

Reviewed 2026-12-22 UTC against `af5f9f1`. The [portfolio review](index.md) records evidence scope, the owner's helper-first priority, and blockers. The public API reports zero inference workflow runs and zero cancelled workflow runs; the last authenticated inventory reported zero registered runners. Historical cache reuse is verified, while EFF-03 retains cancellation validation. Host inventories remain unverified during this review.

1. Run HLP-01 first. After its public command/module contract lands, HLP-02 and HLP-03 may proceed in parallel because their exact writes and primary locks differ. Continue through HLP-04 and HLP-05 before platform lanes; HLP-06 is available on the current Windows host, while HLP-07 and HLP-08 wait for Linux and macOS hosts and qualified images.
2. For one computer, run SGL-01 through SGL-03 on any accessible inference host. For three computers, start FLT-01 and reuse matching single-host evidence. FLT-02, FLT-03, and FLT-04 have independent host write sets. FLT-10 qualifies Vergil's larger model after its baseline. FLT-05 integrates the baseline endpoints; FLT-07 waits for the larger-model verdict.
3. Run TST-03 when a matching runner is registered and its fixture path is verified. Coordinate Docker/memory/GPU resources when CI shares an inference host.
4. Run EFF-03 when GitHub authentication is refreshed and test-PR authorization and overlapping hosted runs are available.

The [Uzu proposal](uzu-support.md) is not schedulable and is excluded from this phase tracker. If promoted later, serialize its router-seeding and documentation phases with FLT-06, SGL-03, and FLT-09 where their write sets overlap.

Serialize overlapping exact writes even across distinct primary locks. HLP-06 through HLP-08 share `docs/cli-acceptance.md` and `docs/platform-support.md`, so their documentation handoffs serialize even when host validation runs independently. HLP-10 shares README/platform documentation with SGL-03 and FLT-09. SGL-01 through SGL-03 and fleet runtime phases share a selected inference host's service resources. FLT-03 and FLT-10 share Vergil. FLT-05/FLT-06 and FLT-01/SGL-02 share fleet or single-host documentation. Portfolio reconciliation is serialized after each phase.

The next implementation handoff for each phase is its plan's `Outcome` and `Focused validation` pair. At completion, remove that phase, update the nearest index, network and this guide, and retain durable evidence in code, tests or user documentation.

| Plan and phase | Primary lock | Eligibility |
| --- | --- | --- |
| [HLP-01](rust-cli-helper.md) | rust-workspace | Ready; no phase prerequisite |
| [HLP-02](rust-cli-helper.md) | cli-configuration | HLP-01 |
| [HLP-03](rust-cli-helper.md) | host-diagnostics | HLP-01 |
| [HLP-04](rust-cli-helper.md) | model-setup | HLP-02, HLP-03, and ACORN or a local fixture |
| [HLP-05](rust-cli-helper.md) | cli-lifecycle | HLP-02, HLP-03, HLP-04 |
| [HLP-06](rust-cli-helper.md) | windows-runtime | HLP-05 and the current Windows Docker host |
| [HLP-07](rust-cli-helper.md) | linux-runtime | Blocked — HLP-05, accessible Linux hosts, fixtures, and published native images |
| [HLP-08](rust-cli-helper.md) | macos-runtime | Blocked — HLP-05, Intel/Apple Silicon Macs, MLX prerequisites, and compatible images |
| [HLP-09](rust-cli-helper.md) | cli-release | HLP-06, HLP-07, HLP-08, and release permissions |
| [HLP-10](rust-cli-helper.md) | onboarding-documentation | HLP-09 and installable published artifacts |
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
| [EFF-03](build-and-runtime-efficiency.md) | ci-workflow | Blocked — refresh GitHub authentication, then obtain an authorized test PR and overlapping PR/control runs |
| [ROT-01](root-image.md) | container-image | Ready; serialize Dockerfile, Makefile, CI, and README writes with other lanes |
| [ROT-02](root-image.md) | image-release | ROT-01, owner-authorized GHCR push, and an NVIDIA host |
