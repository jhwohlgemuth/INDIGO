# Dependency network

Only phase prerequisites are blockers. Integration-lock conflicts require serialization, not prerequisite edges. External host, model, registry and fixture availability is required where named; waiting does not consume active budgets.

Reviewed 2026-12-22 UTC against `af5f9f1`. See the [portfolio index](index.md) and [execution lanes](parallel-execution.md). Evidence and phase details live in the linked plans.

## [Make INDIGO a one-command local application](rust-cli-helper.md)

- HLP-01: No phase prerequisite; pinned Rust toolchain and dependency downloads must be available at execution time
- HLP-02: HLP-01
- HLP-03: HLP-01
- HLP-04: HLP-02, HLP-03; compatible ACORN executable or an already-downloaded local GGUF for acceptance
- HLP-05: HLP-02, HLP-03, HLP-04
- HLP-06: HLP-05; current Windows Docker Desktop host and approved small GGUF
- HLP-07: HLP-05; accessible Linux x86_64 and ARM64 hosts plus published native CPU/CUDA images and approved fixtures
- HLP-08: HLP-05; accessible Intel and Apple Silicon Macs plus accepted MLX/native prerequisites and published compatible images
- HLP-09: HLP-06, HLP-07, HLP-08; release publishing and provenance permissions
- HLP-10: HLP-09; published artifacts remain installable during fresh-user walkthroughs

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

## [Test model serving before releasing images](runtime-ci.md)

- TST-03: Register a Linux ARM64 runner with Docker, the `indigo-inference` label, and the approved fixture at the workflow-selected path. The public API currently returns zero inference runs; the last authenticated inventory returned zero runners.

## [Verify hosted PR supersession cancellation](build-and-runtime-efficiency.md)

- EFF-03: Refreshed GitHub authentication, an authorized test-owned PR, and overlapping hosted PR/control runs. Admin/push permissions were verified in the prior review.

## [Build a root-user INDIGO image variant](root-image.md)

- ROT-01: No phase prerequisite
- ROT-02: ROT-01; owner-authorized GHCR push and an NVIDIA host

## Proposed: [Add optional Apple Silicon Uzu inference support](uzu-support.md)

Uzu phases are proposal sketches, not executable prerequisites or blockers. Promotion requires a qualified Apple Silicon Mac, a usable Uzu-format checkpoint, upstream source/toolchain access, and a phase-test review of every remaining sketch.
