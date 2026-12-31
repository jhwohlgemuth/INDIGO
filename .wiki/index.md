# INDIGO planning portfolio

## Portfolio order

This portfolio contains 5 executable plans and 1 proposed plan. Recommended execution order accounts for impact, readiness, remaining complexity, verified evidence, and the owner's explicit onboarding priority. The proposed plan is listed last and excluded from executable totals and priorities.

| Order | Plan | Remaining outcome | Impact | Difficulty |
| --- | --- | --- | --- | --- |
| 1 | [Make INDIGO a one-command local application](rust-cli-helper.md) | Ship a prebuilt cross-platform helper for diagnosis, setup, lifecycle, readiness, and browser access | critical | high |
| 2 | [Use local models on one or three ARM64 GPU hosts](local-model-fleet.md) | Qualify a standalone inference host or three model endpoints with an INDIGO gateway | high | high |
| 3 | [Test model serving before releasing images](runtime-ci.md) | Run manual CPU model acceptance | high | medium |
| 4 | [Verify hosted PR supersession cancellation](build-and-runtime-efficiency.md) | Observe PR cancellation while push/manual work continues | medium | medium |
| 5 | [Build a root-user INDIGO image variant](root-image.md) | Verify the root image in hosted CI, then publish it | medium | medium |
| 6 | [Add optional Apple Silicon Uzu inference support](uzu-support.md) | Proposed: qualify and integrate a pinned native Uzu service | medium | high |

## Portfolio currency review

Last full review was 2026-12-22 UTC. Reviewed the complete wiki portfolio against checkout `af5f9f1`, recent history, current Docker/Compose/Make configuration, router/client templates, startup seeding, shell/model checks, durable platform/performance/inference documentation, and the public GitHub Actions API. The worktree was clean at review start. Commit `af5f9f1` added the cross-platform `.env.local` configuration scripts and simplified quick-start documentation; it did not add a lifecycle helper, Rust workspace, or helper release pipeline. CodeGraph confirmed indexed code and planning-validator structure; configuration, workflow, shell, PowerShell, and wiki sources outside its index were inspected directly.

The Rust helper plan also reviewed the sibling ACORN checkout at commit `3c5fdf0bd8654eaf4eb7c922d2f1345403183fc2`. ACORN's relevant workspace, `acorn-cli`, configuration resolution, bounded process, doctor, test, and build files were clean relative to that commit; unrelated diagram, web, desktop, and planning changes exist in its worktree. INDIGO will reuse ACORN's small CLI structural patterns without importing its crates or configuration schema.

The public API confirms current successful Container history, zero cancelled workflow runs, and zero inference workflow runs. Historical cache reuse remains verified and preserved in [performance evidence](../docs/performance.md#hosted-ci-evidence-reviewed-2026-11-29). The last authenticated review returned zero registered runners; the local GitHub credential was expired during this review, so runner registration and repository permissions were not refreshed.

Host access, actual Vergil/Sparda model inventories, tool-capable checkpoints, and current Uzu build/API behavior remain unresolved. The three inference hosts were not contacted in this review. Recorded [Dante/Windows/MLX acceptance](../docs/platform-support.md) remains durable baseline evidence, with scope and dates retained in that document. The single-host, fleet, and Uzu implementation files named by the plans remain absent.

On 2026-12-31 the owner requested a root-user image variant, tracked in [root-image.md](root-image.md). That addition was a scoped review of the image build, not a portfolio review.

The other four executable plans retain unfinished stable IDs and five-hour phase caps. HLP-01 is ready without an external prerequisite. HLP-07 and HLP-08 keep unavailable Linux/macOS acceptance hosts explicit as blocked external validation. FLT-10 separates larger-model qualification from Vergil baseline setup. Uzu remains proposed and contributes no executable work, effort, blocker, or priority entry. No plan is ready to retire.

On 2026-12-22 the owner made the Rust helper the portfolio's top priority because the current researcher onboarding still exposes Docker, Compose overlays, environment mechanics, and readiness interpretation. This explicit owner priority overrides the prior host-fleet ordering until the helper is delivered, blocked, or reprioritized.

### Top 10 priorities

| Rank | Plan | Next phase | Primary lock |
| --- | --- | --- | --- |
| **1** | [Make INDIGO a one-command local application](rust-cli-helper.md) | HLP-01 — establish the Rust workspace and CLI contract | rust-workspace |
| **2** | [Use local models on one or three ARM64 GPU hosts](local-model-fleet.md) | SGL-01 — qualify one accessible inference host | single-host-runtime |
| **3** | [Test model serving before releasing images](runtime-ci.md) | TST-03 — blocked on a registered Linux ARM64 runner and readable fixture | inference-validation |
| 4 | [Verify hosted PR supersession cancellation](build-and-runtime-efficiency.md) | EFF-03 — blocked on refreshed GitHub authentication and an authorized overlapping-run exercise | ci-workflow |
| 5 | [Build a root-user INDIGO image variant](root-image.md) | ROT-01 — build and verify the root variant | container-image |

## Execution and blockers

- HLP-01 is the first work to pick up. HLP-02 and HLP-03 can proceed in parallel after its command/module contract lands; HLP-07 and HLP-08 remain blocked on Linux and macOS acceptance hosts and qualified release images.
- SGL-01 can qualify any one accessible inference host; FLT-01 inventories all three. Host connection and file paths must be verified at phase entry.
- TST-03 awaits Linux ARM64 runner registration, Docker, and the approved artifact at the workflow-selected path.
- EFF-03 awaits refreshed GitHub authentication and authorization for an overlapping test-PR/control-run exercise. Admin/push permissions were verified in the prior review.
- Preserve the independent one-computer path SGL-01 through SGL-03 and the three-host expansion. Their matching host write sets and shared documentation require serialization even when primary locks differ.
- ROT-01 is implemented and awaits the hosted Container workflow. ROT-02 awaits ROT-01, an owner-authorized GHCR push, and an NVIDIA host.
- Uzu is proposed, not blocked executable work. Its UZU-01 sketch identifies the Mac, checkpoint, and source/toolchain evidence required before promotion.

## Navigation

- [Dependency network](plan-network.md)
- [Parallel lanes and integration locks](parallel-execution.md)
- [One- and three-host README roadmap](../README.md#if-you-have-one-inference-host)

## Planning convention

Applied the installed [planning skill](../.agents/skills/planning/SKILL.md) and its plan, state, and rubric references. Plan creation dates follow each file's first-add commit: 2026-10-22 for build efficiency and runtime CI, 2026-10-25 for Uzu support, 2026-11-29 for the local-model fleet, 2026-12-22 for the Rust helper, and 2026-12-31 for the root image. Updated dates reflect this review. Tags use canonical `os:` labels, no phase-less Plan or non-Markdown planning asset exists, and the implementation handoff is recorded in [progress.md](progress.md).

Use `execution: phased` and `phase_budget_hours: 5` for executable plans. Derive committed plan status from the most urgent phase. Proposed plans remain last and outside executable counts, priorities, and phase tracking. Indexes, network, and lanes are navigation records. Any future coordination Epic needs explicit coordination metadata, a unique `E-` code, dated frontmatter, child-plan links, and no execution phases. At each planning session check scope currency; repeat a full review at least monthly while planning is active. Preserve durable evidence and remove completed phases. Retire a plan once all outcomes pass.

Keep native CUDA inference on the inference hosts and workspace MCP tools with the selected checkout. Keep Uzu opt-in against the accepted MLX baseline. Keep model acquisition explicit and resource defaults grounded in measurements.
