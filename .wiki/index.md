# INDIGO planning portfolio

Updated 2026-11-29. This portfolio contains 3 executable plans, including one high impact plan. Sorting is impact descending, then difficulty ascending; ties favor user-visible correctness and stronger evidence. Execution order is in the [parallel guide](parallel-execution.md): TST-03 awaits a GitHub Actions runner and the current changes landing. Difficulty is relative remaining engineering complexity, not elapsed duration. Every phase is capped at five active hours; larger plans have multiple phases. The qualified Apple Silicon MLX path passes streaming, tool calls, default OpenCode selection, and restart preservation; optional Uzu support waits on a Uzu-format checkpoint and upstream source/toolchain access.

| Rank | Remaining outcome | Impact | Difficulty |
| --- | --- | --- | --- |
| 1 | [Test service behavior before releasing images](runtime-ci.md) | high | medium |
| 2 | [Reduce measured build and idle resource costs](build-and-runtime-efficiency.md) | medium | high |
| 3 | [Add optional Apple Silicon Uzu inference support](uzu-support.md) | medium | high |

## Navigation

- [Dependency network](plan-network.md)
- [Parallel lanes, integration locks, and high impact launch order](parallel-execution.md)

## Review scope and limitations

Inspected all tracked application scripts, service definitions, image/build configuration, agent/router templates, CI and user/architecture documentation. No CodeGraph directory exists. The initial worktree was clean. Recent history includes the portability merge, user-story work and source-built inference support; recommendations account for existing CPU/isolated overrides, loopback publishing, pinned Pinokio and bounded OpenViking retries. Local implementation now includes bounded parallel health checks, safe model config seeding, literal MCP workspace argument handling through fixed child wrappers, standalone router configuration persistence, corrected OpenViking access documentation, standalone GPU selection, a strict non-evaluating environment contract, transactional instance generation with base-port collision rejection, a fixed 10732 internal inference contract with configurable host publishing, pinned direct OCI bases and CI tools, guarded Homebrew tool versions, and a verified first-response documentation route.

All Compose combinations pass configuration validation. Docker Desktop is available. The pinned ARM64 image builds; native and routed Qwen3 MLX streaming, a structured tool-result round trip, default OpenCode selection, and full stop/restart preservation pass. The complete ARM64 container/MCP runtime smoke also passes with the pinned code-server overlay recorded in `docs/platform-support.md`. The published Linux CI run at 75c4d64 passes tool installation, shell checks, lint, the pinned CPU image build, content smoke, startup, both bundled MCP protocol checks, and shutdown. Local `make check`, pinned llama.cpp CPU image build/metadata validation, and isolated MCP protocol probes also pass. Controlled build/cache and no-model idle measurements are recorded in `docs/performance.md`; host power remained unavailable, so no energy claim is made. Review is not a vulnerability audit.

Dante now has two user-approved GGUF fixtures. The 20B fixture passed routed completions in disposable ARM64 CPU and native NVIDIA GB10 CUDA containers; [platform and artifact evidence](../docs/platform-support.md) and [CPU workflow model evidence](../docs/inference-validation.md) are durable. The 120B fixture is approved but unrun. The manual GitHub Actions CPU inference workflow remains unrun pending a matching runner and publication of the local changes; runner registration was not independently verified through GitHub. A native x86_64 build of the new CUDA target remains unverified because the cross-platform attempt stopped in QEMU before that target ran.

## Planning convention

Uses the [okf-plan-browser planning skill](https://github.com/jhwohlgemuth/okf-plan-browser/blob/main/.agents/skills/planning/SKILL.md), read on 2026-10-22 (skill blob 0b14e9d2e20632ff2abe83b844838a288bc99689). Validation used its validate_wiki.py blob cdeedab808a05e06eaf7a1663005569f35797e4d. Plans represent remaining work: preserve stable unfinished phase IDs, prune finished phases, and delete a plan plus its index/network/lane references once acceptance criteria are satisfied. Preserve durable evidence outside this wiki. At four active hours stop adding behavior and reserve the last hour for validation and handoff.

## Decisions retained for future execution

Keep the current single-container development architecture; do not undertake a microservice rewrite. Keep OpenViking dev mode container-local and make authenticated host access opt-in. Use the accepted Apple Silicon MLX path as the baseline for optional Uzu support; Uzu still requires its own format checkpoint and source/toolchain qualification. Other native ARM64 and GPU backends remain separate decisions. Treat model acquisition as ACORN-owned for existing modes; Uzu-format checkpoints are explicitly selected in its opt-in host mode. Prefer opt-in resource presets until measurements justify changing defaults.

