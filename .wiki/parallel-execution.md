# Parallel execution guide

This is a scheduling reference, not authorization to start agents or product changes. Schedule only phases whose prerequisites and validation resources are available. Hold one primary integration lock per phase and never overlap exact file write sets, even when primary locks differ. README, Dockerfile, Makefile, CI, and wiki reconciliation are common conflict surfaces. Serialize portfolio updates after each handoff.

## High impact implementation queue

Updated 2026-11-29. Dante has an approved 20B GGUF fixture, CPU builder, and NVIDIA GB10. The new CUDA-free CPU target returned a routed completion and passed ARM64 container/MCP runtime smoke; the native CUDA target detected the GB10 and returned a routed completion with `llama-server` listed as a GPU compute process. The 120B file is approved but unrun. The qualified Qwen3 MLX path passes. The manual GitHub Actions CPU inference job remains unrun; no runner process was observed on Dante, GitHub registration was not independently checked, and the workflow changes are still local. A native x86_64 build of the new CUDA target remains unverified after QEMU failed in a shared Rust stage.

1. Run TST-03 after the current changes land and a matching GitHub Actions runner is registered; dispatch its `20b` choice and publish the job summary.
2. Run UZU-01 when a usable Uzu-format checkpoint and upstream source/toolchain are available; use the recorded MLX result as its comparison baseline. Its later phases follow in order. TST-03 and UZU-01 may proceed in parallel when their separate prerequisites are met.

The next implementation handoff for each phase is its plan's `Outcome` and `Focused validation` pair. At completion, remove that phase, update the nearest index, network and this guide, and retain durable evidence in code, tests or user documentation.

| Plan and phase | Primary lock | Eligibility |
| --- | --- | --- |
| [TST-03](runtime-ci.md) | inference-validation | Blocked: local workflow changes must land and a matching GitHub Actions runner must be registered |
| [UZU-01](uzu-support.md) | mac-inference-validation | Blocked: usable Uzu checkpoint and upstream source/toolchain; MLX baseline and Apple Silicon host are available |
| [UZU-02](uzu-support.md) | mac-host-runtime | UZU-01 and recorded source/toolchain/checkpoint contract |
| [UZU-03](uzu-support.md) | router-config-seeding | UZU-02 |
| [UZU-04](uzu-support.md) | mac-mode-orchestration | UZU-03 |
| [UZU-05](uzu-support.md) | mac-inference-validation | UZU-04 and qualified Mac host/checkpoint |
| [EFF-03](build-and-runtime-efficiency.md) | ci-workflow | Blocked: no authenticated test-PR permission; recent hosted runs do not provide a successful cache pair or cancellation evidence |

