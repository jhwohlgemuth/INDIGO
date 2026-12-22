# Dependency network

Only phase prerequisites are blockers. Integration-lock conflicts require serialization, not prerequisite edges. External host, model, registry and fixture availability is required where named; waiting does not consume active budgets.

Reviewed 2026-12-22 UTC. See the [portfolio index](index.md) and [execution lanes](parallel-execution.md). Evidence and phase details live in the linked plans.

## [Test model serving before releasing images](runtime-ci.md)

- TST-03: Register a Linux ARM64 runner with Docker, the `indigo-inference` label, and the approved fixture at the workflow-selected path. The public API currently returns zero inference runs; the last authenticated inventory returned zero runners.

## [Use local models on one or three ARM64 GPU hosts](local-model-fleet.md)

- SGL-01: Access to any one inference host and a suitable existing local GGUF
- SGL-02: SGL-01; a tool-capable model and two suitable local artifacts for model-switch validation
- SGL-03: SGL-02; maintenance window for the test-owned local service

- FLT-01: Read access to Dante, Vergil, Sparda, and their model roots
- FLT-02: FLT-01; chosen ARM64 image available on Dante
- FLT-03: FLT-01; chosen image and local baseline model available on Vergil
- FLT-10: FLT-03; complete selected large-model artifact and resource window on Vergil
- FLT-04: FLT-01; chosen image and local baseline model available on Sparda
- FLT-05: FLT-02, FLT-03, FLT-04; verified pinned peer schema and private transport
- FLT-06: FLT-05; passing structured tool-call/result contract on at least one model
- FLT-07: FLT-06, FLT-10; all qualified endpoints available
- FLT-08: FLT-07; agreed maintenance window
- FLT-09: FLT-08; durable evidence for all acceptance criteria

## [Add optional Apple Silicon Uzu inference support](uzu-support.md)

- UZU-01: Qualified Apple Silicon Mac, usable Uzu-format checkpoint, and upstream source/toolchain access; accepted MLX baseline is recorded in `docs/platform-support.md`
- UZU-02: UZU-01 and its recorded immutable source/toolchain/checkpoint contract
- UZU-03: UZU-02
- UZU-04: UZU-03
- UZU-05: UZU-04; qualified Mac/Docker host and approved checkpoint

## [Verify hosted PR supersession cancellation](build-and-runtime-efficiency.md)

- EFF-03: Refreshed GitHub authentication, an authorized test-owned PR, and overlapping hosted PR/control runs. Admin/push permissions were verified in the prior review.
