# INDIGO planning portfolio

## Executable plans

This portfolio contains 4 executable plans. Recommended execution order accounts for impact, readiness, remaining complexity, and verified evidence.

| Order | Plan | Remaining outcome | Impact | Difficulty |
| --- | --- | --- | --- | --- |
| 1 | [Test service behavior before releasing images](runtime-ci.md) | Repair the current hosted shell gate and run manual CPU model acceptance | high | medium |
| 2 | [Use local models on one or three ARM64 GPU hosts](local-model-fleet.md) | Qualify a standalone inference host or three model endpoints with an INDIGO gateway | high | high |
| 3 | [Verify hosted PR supersession cancellation](build-and-runtime-efficiency.md) | Observe PR cancellation while push/manual work continues | medium | medium |
| 4 | [Add optional Apple Silicon Uzu inference support](uzu-support.md) | Qualify and integrate a pinned native Uzu service | medium | high |

## Portfolio currency review

Last full review was 2026-11-29 UTC. Reviewed all seven wiki files against checkout `6814f0f`, recent history, current Docker/Compose/Make configuration, router/client templates, startup seeding, shell/model checks, and durable platform/performance/inference documentation. The worktree already contained the README roadmap and ongoing wiki changes. No CodeGraph directory exists.

Live read-only GitHub checks verified current Container jobs/logs, the two successful historical build/cache logs, all twelve returned PR runs, runner registration, inference run history, and repository permissions. The current Container run fails Linux shfmt before build while Windows configuration passes. Historical cache reuse is verified and preserved in [performance evidence](../docs/performance.md#hosted-ci-evidence-reviewed-2026-11-29). No PR cancellation result was found. Zero registered runners and zero manual inference runs were returned.

Host access, actual Vergil/Sparda model inventories, tool-capable checkpoints, and current Uzu build/API behavior remain unresolved. The three inference hosts were not contacted in this review. Recorded [Dante/Windows/MLX acceptance](../docs/platform-support.md) remains durable baseline evidence, with scope and dates retained in that document.

Every executable plan retains unfinished stable IDs and five-hour phase caps. TST-04 is the newly bounded CI repair. FLT-10 separates larger-model qualification from Vergil baseline setup. All four plans retain unfinished acceptance outcomes, so none is retired.

## Execution and blockers

- Start TST-04 with the pinned formatting/lint tools. SGL-01 can qualify any one accessible inference host; FLT-01 inventories all three. Host connection and file paths must be verified at phase entry.
- TST-03 awaits Linux ARM64 runner registration, Docker, and the approved artifact at the workflow-selected path.
- EFF-03 awaits TST-04 and authorization for an overlapping test-PR/control-run exercise. GitHub authentication and admin/push permissions are verified.
- UZU-01 awaits a qualified Apple Silicon host, an explicit usable checkpoint, and source/toolchain access. Later Uzu phases depend on its pinned contract.
- Preserve the independent one-computer path SGL-01 through SGL-03 and the three-host expansion. Their matching host write sets and shared documentation require serialization even when primary locks differ.

## Navigation

- [Dependency network](plan-network.md)
- [Parallel lanes and integration locks](parallel-execution.md)
- [One- and three-host README roadmap](../README.md#if-you-have-one-inference-host)

## Planning convention

Applied the installed [planning skill](../.agents/skills/planning/SKILL.md) and all four routed references. Compared them with the [official current guide](https://www.jasonwohlgemuth.com/okf-plan-browser/planning), its current skill entrypoint, lifecycle, five-hour slices, templates, portfolio review, and evidence-review reference. The official version additionally requires dates, canonical OS tags, and an `Order | Plan` ranking table. Dates were first adopted on 2026-11-29 for each existing Plan, using that same current UTC date for both `created` and `updated`.

Use `execution: phased` and `phase_budget_hours: 5` for executable plans. Indexes, network, and lanes are navigation records. Any future coordination Epic needs explicit coordination metadata, dated frontmatter, child-plan links, and no execution phases. At each planning session check scope currency; repeat a full review at least monthly while planning is active. Preserve durable evidence and remove completed phases. Retire a plan once all outcomes pass.

Keep native CUDA inference on the inference hosts and workspace MCP tools with the selected checkout. Keep Uzu opt-in against the accepted MLX baseline. Keep model acquisition explicit and resource defaults grounded in measurements.
