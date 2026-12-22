---
type: Plan
title: Make INDIGO a one-command local application
description: Ship a prebuilt Rust CLI that diagnoses the host, configures a small model, and manages INDIGO without exposing Docker or shell environment mechanics.
created: "2026-12-22"
updated: "2026-12-22"
difficulty: high
impact: critical
package: [indigo, indigo-cli]
tags: [cli, onboarding, rust, configuration, distribution, os:windows, os:linux, os:macos]
status: ready
execution: phased
phase_budget_hours: 5
---

# Make INDIGO a one-command local application

## Outcome

A researcher can install one prebuilt `indigo` executable, run `indigo setup`
and `indigo start`, receive a real model response, open the local workspace,
inspect status or logs, and stop the application without knowing Docker Compose,
container paths, shell syntax, or GPU runtime flags. Windows, Linux, and macOS
use the same command vocabulary and configuration contract. Platform-specific
limitations remain visible in `indigo doctor` and machine-readable status rather
than appearing as unexplained subprocess failures.

## Current evidence

Reviewed 2026-12-22 UTC against INDIGO checkout `af5f9f1`, the clean worktree at
review start, current Compose overlays, environment validator, model scripts,
runtime smoke tests, CI workflows, and durable platform evidence. Commit
`af5f9f1` added `scripts/configure.ps1`, `scripts/configure.sh`, their contract
test, and `.env.local` quick-start documentation. Those scripts prove a useful
configuration seam, but a new user still chooses a platform command, installs or
invokes ACORN separately, copies a long Compose command, interprets health
states, and knows which overlay applies. INDIGO currently has no `Cargo.toml`,
Rust package, CLI release workflow, prebuilt helper artifact, or host-level
doctor command. Existing GitHub workflows validate the container and a manual
ARM64 inference job; neither publishes a host helper.

The sibling ACORN checkout at `~/dev/re/acorn` was inspected read-only at commit
`3c5fdf0bd8654eaf4eb7c922d2f1345403183fc2` (2026-12-21). Its worktree contains
unrelated diagram, web, desktop, and planning changes; the referenced workspace,
CLI, configuration, process, test, and build files were not among those changes.
The useful patterns are:

- a Rust workspace with a dedicated `crates/acorn-cli` package and one named
  binary;
- a thin `main.rs` that loads process-level concerns, parses Clap arguments, and
  delegates command execution;
- command definitions in `cli`, behavior under `commands`, and shared typed
  facilities outside command dispatch;
- explicit configuration paths taking precedence over deterministic discovery,
  with typed parsing, unknown-field rejection, and focused resolution tests;
- read-only `doctor` behavior by default, with structured reporting and no
  automatic repair unless the user selects a separately reviewed action;
- bounded, checked subprocess execution with cancellation and captured output;
- `assert_cmd` integration tests, snapshot-stable help/output contracts, shell
  completions, a pinned Rust toolchain, strict workspace lints, and explicit
  cross-target release builds.

INDIGO should reuse those structural conventions, not ACORN's large crate graph,
multi-format research configuration, daemon, database, or desktop layers. The
helper remains a small control-plane binary around INDIGO's existing Compose,
router, smoke-test, and ACORN model-acquisition contracts.

## User contract

The normal first-run path is intentionally short:

```text
indigo doctor
indigo setup
indigo start
indigo open
```

Routine operation is:

```text
indigo status
indigo logs --follow
indigo stop
```

The first release exposes these commands:

| Command | Contract |
| --- | --- |
| `indigo doctor [--format text|json]` | Read-only host, Docker, accelerator, port, storage, ACORN, model, and project diagnosis with one recommended action per failure. |
| `indigo setup [--model PATH] [--model-repository ID] [--profile auto|cuda|cpu|mlx] [--yes] [--force]` | Select or acquire one small model, generate `.env.local` transactionally, and report what will run; do not start services. |
| `indigo start [--wait DURATION]` | Select the qualified platform adapter, start the minimal trial, wait through container/router/model readiness, and finish only after a real completion succeeds. |
| `indigo status [--format text|json]` | Distinguish stopped, starting, router-ready, model-ready, degraded, and failed states. |
| `indigo logs [--follow]` | Show the relevant bounded logs by default and follow them only when requested. |
| `indigo open [code|jupyter|marimo]` | Open a known loopback service after verifying it is ready; default to the beginner workspace. |
| `indigo stop` | Stop containers and native peers while preserving models, configuration, workspace, and named volumes. |
| `indigo completions SHELL` | Generate Bash, Fish, PowerShell, or Zsh completions from the Clap command tree. |

Global options are `--project PATH`, `--env-file PATH`, `--offline`, `--quiet`,
`--verbose`, and `--format text|json` where the command has structured output.
Help text uses researcher-facing language. Docker and Compose terms may appear
under `--verbose` diagnostics, not as the primary explanation.

Destructive reset, volume deletion, remote publication, arbitrary Compose file
execution, and automatic repair are excluded from the first release. A future
repair command must follow ACORN's preview/review/apply pattern rather than
silently changing Docker Desktop, WSL, drivers, firewall rules, or user data.

## Configuration contract

Persist runtime selection in the existing ignored `.env.local`; do not invent a
second user configuration format. Parse the repository's deliberately small env
grammar as data and map it into a typed Rust `Configuration`. Unknown or duplicate
keys, unsupported values, paths outside the selected project/model roots, and
non-loopback publishing fail before a subprocess starts.

Precedence is deterministic:

1. explicit command-line options for the current operation;
2. `--env-file PATH` when supplied;
3. `<project-root>/.env.local` when present;
4. `<project-root>/.env` for release identity and defaults only.

`--project` identifies the checkout explicitly. Otherwise discovery walks from
the current directory to the nearest directory containing both `compose.yaml`
and `.env`, then stops at the filesystem root. Unlike ACORN's multi-format
application configuration, INDIGO discovers exactly one local env file and
never searches user-global directories for runtime authority. Platform project
directories may hold only non-authoritative cache/update metadata in a later
release.

`indigo setup` writes a sibling temporary file, validates the complete typed
configuration and rendered Compose model, then atomically replaces
`.env.local`. It preserves an existing file unless `--force` is explicit. The
CLI passes a controlled environment to child processes so ambient shell values
cannot silently override persisted INDIGO keys. Credentials never enter
`.env.local`, command output, debug logs, or generated support reports.

## Architecture

```mermaid
flowchart LR
    Main[Thin main.rs] --> Cli[Clap command model]
    Cli --> Dispatch[Command dispatch]
    Dispatch --> Config[Typed env and project discovery]
    Dispatch --> Doctor[Read-only diagnostics]
    Dispatch --> Setup[ACORN model setup]
    Dispatch --> Lifecycle[Lifecycle commands]
    Doctor --> Process[Bounded process runner]
    Setup --> Process
    Lifecycle --> Process
    Lifecycle --> Platform[Windows / Linux / macOS adapter]
    Platform --> Compose[Docker Compose]
    Platform --> Native[Optional native MLX peer]
    Lifecycle --> Probe[Router and completion probes]
```

Use one workspace package, `crates/indigo-cli`, until a second consumer proves a
library split is useful. Keep `main.rs` limited to tracing/error initialization,
argument parsing, cancellation setup, and dispatch. Put the public command model
in `cli.rs`, command implementations under `commands/`, configuration/project
resolution in dedicated modules, checked child-process execution in
`process.rs`, and OS selection under `platform/`. Traits at process and platform
boundaries allow deterministic tests without Docker, browsers, GPUs, network,
or host mutation.

Follow ACORN's strict baseline: pinned stable Rust, `unsafe_code = "forbid"`,
missing documentation for public interfaces, `rustfmt`, Clippy with warnings as
errors in CI, locked dependency resolution, `color-eyre`/typed errors for human
diagnostics, `tracing` for verbose details, `serde` for JSON results, and
`assert_cmd` plus snapshots for the executable contract. Keep dependencies
small; do not import ACORN crates or duplicate its model download client. Invoke
the installed `acorn` binary with argument arrays and checked exit status.

## Platform behavior

| Host | `auto` profile | Required acceptance |
| --- | --- | --- |
| Windows x86_64 with WSL2 and NVIDIA | CUDA minimal Compose using the published INDIGO image | Docker daemon and Compose reachable, GPU visible in the selected container path, routed completion, browser open, stop/restart preservation |
| Windows x86_64 without usable NVIDIA | Published CPU image and CPU overlay | No GPU reservation, routed small-model completion, explicit performance warning |
| Linux x86_64 or ARM64 with NVIDIA | Native-architecture CUDA minimal Compose | Container GPU detection, routed completion, preserved state |
| Linux without usable NVIDIA | Published native-architecture CPU image | Routed small-model completion without CUDA linkage or GPU request |
| Apple Silicon macOS | Existing native MLX peer plus ARM64 router image | Native health, routed stream, structured tool round trip, default client selection, stop/restart preservation |
| Intel macOS | Published Linux/amd64 CPU image in Docker Desktop | Routed small-model completion and explicit lack-of-acceleration warning |

`auto` may select only a path with a published compatible image and a recorded
acceptance contract. It never builds INDIGO locally as an implicit first-run
step. If no qualified image exists, `doctor` reports that release gap and
`start` refuses with a bounded recommendation. CPU images and helper artifacts
must therefore be published before their paths are advertised as automatic.

## Process, output, and failure policy

- Spawn executables directly with argument arrays; never pass user/configuration
  data through a shell command string.
- Bound discovery, Compose, health, model-load, browser, and stop operations with
  separate documented timeouts. Forward Ctrl-C through cooperative cancellation
  and leave services in an inspectable state.
- Keep stdout stable and machine-readable when `--format json` is selected. Send
  progress and diagnostics to stderr. Redact environment values and model paths
  from support output unless the user requests verbose local details.
- Preserve the distinction already documented by INDIGO: container started,
  router live, model usable, and client verified are separate gates.
- Return success only when the requested outcome is true. Use Clap's usage exit
  behavior for invalid arguments, a stable configuration error, a prerequisite
  unavailable error, and an operation failure error; document the numeric map
  and test it before release.
- Never retry a model/tool request automatically after an ambiguous failure.
  Report whether work may have started and let the user choose.

## Dependencies and boundaries

ACORN remains the model discovery/download owner. The helper detects a compatible
`acorn`, invokes `acorn download model` for the approved onboarding fixture when
authorized, and reuses an already selected GGUF without importing ACORN as a
Rust dependency. Offline setup requires a readable local model. INDIGO owns
profile selection, `.env.local`, Compose/native-peer lifecycle, readiness,
browser endpoints, and its support report.

The helper does not replace Docker Desktop or the container runtime, configure
WSL, install GPU drivers, expose non-loopback services, manage remote inference
fleets, edit OpenCode after first-run ownership transfers, or absorb the ACORN
CLI. Fleet lifecycle remains in [the local model fleet plan](local-model-fleet.md).
The existing configuration scripts stay as reviewable zero-install fallbacks
until every platform path and prebuilt CLI artifact passes acceptance.

HLP-06 can use the currently verified Windows Docker/NVIDIA host after the
shared lifecycle is implemented. HLP-07 requires an accessible qualified Linux
host for each advertised architecture/backend. HLP-08 requires an Apple Silicon
Mac, the accepted MLX checkpoint, and native Python/toolchain prerequisites.
Downloads, CI queues, signing credentials, and external hosts are waiting
prerequisites, not active phase time.

## Acceptance criteria

- A new user on each advertised platform installs a prebuilt helper without a
  Rust toolchain, runs `indigo doctor`, `indigo setup`, `indigo start`, and
  receives a real routed completion without editing `.env` or invoking Docker.
- `setup` is deterministic, transactional, idempotent without `--force`, and
  produces configuration equivalent to the accepted shell/PowerShell fallback.
- `start`, `status`, `logs`, `open`, and `stop` preserve user state and report
  the same lifecycle stages and failure vocabulary across platforms.
- Text output is readable without infrastructure knowledge; JSON schemas, exit
  codes, help, and completions are regression-tested.
- Windows CUDA and CPU, Linux CUDA and CPU for each published architecture, and
  Apple Silicon MLX have recorded image/binary/model identities and real runtime
  acceptance. Unsupported combinations fail before mutation.
- Release artifacts include checksums and provenance for Windows, Linux, and
  macOS targets. Installer scripts verify artifacts before replacement and do
  not require administrator access for the default per-user install.
- The README first-run path is no longer than install, `indigo setup`, and
  `indigo start`; advanced Docker/Compose and fallback scripts remain available
  outside the primary path.

## Validation strategy

Unit-test env parsing, precedence, path containment, profile selection, state
derivation, redaction, and error mapping. Use fake process/platform adapters for
command tests and `assert_cmd` for help, text, JSON, exit-code, cancellation, and
completion contracts. Render Compose with test-owned env files. Run disposable
real-runtime acceptance separately on Windows, Linux, and macOS; record whether
CPU, CUDA, or MLX was actually exercised. No unit or mock result substitutes for
the routed completion gate.

# Execution phases

## HLP-01 — Establish the Rust workspace and CLI contract

- Status: ready
- Budget: 5 active hours maximum
- Prerequisites: none
- Exact write set: `Cargo.toml`, `Cargo.lock`, `rust-toolchain.toml`, `.rustfmt.toml`, `clippy.toml`, `crates/indigo-cli/Cargo.toml`, `crates/indigo-cli/src/main.rs`, `crates/indigo-cli/src/lib.rs`, `crates/indigo-cli/src/cli.rs`, `crates/indigo-cli/src/commands/mod.rs`, `crates/indigo-cli/tests/help.rs`
- Primary integration lock: rust-workspace
- Outcome: A pinned, strictly linted `indigo` binary exposes the documented command tree, global options, version/help, Markdown help, and four shell completion formats while delegating through a typed command boundary; behavior may be placeholder-only outside help/completions.
- Focused validation: `cargo fmt --all --check`; `cargo clippy -p indigo-cli --all-targets -- -D warnings`; `cargo test -p indigo-cli --test help`; generated help and completion snapshots
- Handoff: Record the pinned toolchain, dependency rationale, binary size, help snapshots, and the exact public command vocabulary that HLP-02 and HLP-03 must implement.

## HLP-02 — Implement typed project and environment resolution

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: HLP-01
- Exact write set: `crates/indigo-cli/Cargo.toml`, `crates/indigo-cli/src/lib.rs`, `crates/indigo-cli/src/config.rs`, `crates/indigo-cli/src/project.rs`, `crates/indigo-cli/tests/config.rs`, `crates/indigo-cli/tests/fixtures/base.env`, `crates/indigo-cli/tests/fixtures/local.env`
- Primary integration lock: cli-configuration
- Outcome: The CLI discovers or accepts one project, parses `.env` and `.env.local` without evaluation, applies the documented precedence, validates paths/ports/loopback policy, redacts sensitive diagnostics, and can render a transactional candidate `.env.local` without writing it.
- Focused validation: `cargo test -p indigo-cli --test config`; `cargo clippy -p indigo-cli --all-targets -- -D warnings`; compare rendered fixtures with `scripts/check.sh`
- Handoff: Record the typed fields, precedence table, containment cases, redaction cases, and byte-for-byte fixture differences from the fallback scripts.

## HLP-03 — Add bounded process execution and read-only doctor

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: HLP-01
- Exact write set: `crates/indigo-cli/Cargo.toml`, `crates/indigo-cli/src/lib.rs`, `crates/indigo-cli/src/process.rs`, `crates/indigo-cli/src/platform/mod.rs`, `crates/indigo-cli/src/commands/mod.rs`, `crates/indigo-cli/src/commands/doctor.rs`, `crates/indigo-cli/tests/doctor.rs`
- Primary integration lock: host-diagnostics
- Outcome: `indigo doctor` performs bounded, cancellable, read-only checks for project discovery, Docker/Compose, host architecture, accelerator path, ports, storage, ACORN, model/config presence, and supported release profile, with stable text and JSON findings and no automatic fixes.
- Focused validation: `cargo test -p indigo-cli --test doctor`; fake executable timeout/cancellation/redaction tests; `cargo run -p indigo-cli -- doctor --format json` on the current Windows host
- Handoff: Record the finding schema, timeout table, exit mapping, observed host report, and any check deferred to a platform phase.

## HLP-04 — Make setup select or acquire a model transactionally

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: HLP-02, HLP-03
- Exact write set: `crates/indigo-cli/src/cli.rs`, `crates/indigo-cli/src/config.rs`, `crates/indigo-cli/src/model.rs`, `crates/indigo-cli/src/commands/mod.rs`, `crates/indigo-cli/src/commands/setup.rs`, `crates/indigo-cli/tests/setup.rs`
- Primary integration lock: model-setup
- Outcome: `indigo setup` selects one existing GGUF or, with authorization, invokes ACORN for the approved small fixture, verifies the resulting file, selects a supported profile, and atomically writes `.env.local` with parity to both fallback configure scripts.
- Focused validation: `cargo test -p indigo-cli --test setup`; fake ACORN success/failure/offline tests; fallback parity test for one, zero, and multiple models; `docker compose --env-file <fixture> -f compose.yaml -f compose/minimal.yaml config --quiet`
- Handoff: Record the ACORN version/argument contract, selected fixture identity, overwrite/offline behavior, and preserved fallback parity evidence.

## HLP-05 — Implement the shared lifecycle and readiness state machine

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: HLP-02, HLP-03, HLP-04
- Exact write set: `crates/indigo-cli/Cargo.toml`, `crates/indigo-cli/src/cli.rs`, `crates/indigo-cli/src/compose.rs`, `crates/indigo-cli/src/readiness.rs`, `crates/indigo-cli/src/commands/mod.rs`, `crates/indigo-cli/src/commands/start.rs`, `crates/indigo-cli/src/commands/status.rs`, `crates/indigo-cli/src/commands/logs.rs`, `crates/indigo-cli/src/commands/open.rs`, `crates/indigo-cli/src/commands/stop.rs`, `crates/indigo-cli/tests/lifecycle.rs`
- Primary integration lock: cli-lifecycle
- Outcome: Platform-neutral `start`, `status`, `logs`, `open`, and `stop` use injected process/platform adapters, preserve state, distinguish every readiness gate, run a real completion probe before model-ready success, and handle timeout/cancellation/ambiguous requests without shell execution.
- Focused validation: `cargo test -p indigo-cli --test lifecycle`; deterministic fake-state transition, timeout, cancellation, URL allowlist, JSON, and exit-code tests; Compose argument snapshots
- Handoff: Record the state machine, subprocess arguments, timeout policy, browser allowlist, and adapter interface required by HLP-06 through HLP-08.

## HLP-06 — Qualify Windows CUDA and CPU operation

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: HLP-05; access to the current Windows Docker Desktop host and approved small GGUF
- Exact write set: `crates/indigo-cli/src/platform/windows.rs`, `crates/indigo-cli/tests/windows.rs`, `docs/cli-acceptance.md`, `docs/platform-support.md`
- Primary integration lock: windows-runtime
- Outcome: Windows selects WSL2 Docker Desktop, CUDA when container GPU access is usable, and the published CPU image otherwise; a test-owned quick-start completes setup/start/status/open/stop and restart preservation without PowerShell-specific user steps.
- Focused validation: `cargo test -p indigo-cli --test windows`; real Windows CUDA completion and GPU observation; real CPU completion without a GPU reservation; preserved `.env.local`, router state, and client configuration after restart
- Handoff: Record Windows/build/image/model identities, Docker/WSL/GPU evidence, command transcript, timings, state hashes, CPU warning, and any repair phase required.

## HLP-07 — Qualify Linux CUDA and CPU operation

- Status: blocked
- Budget: 5 active hours maximum
- Prerequisites: HLP-05; accessible Linux x86_64 and ARM64 hosts for every architecture/profile advertised by the release; approved small GGUFs and published native CPU/CUDA images
- Exact write set: `crates/indigo-cli/src/platform/linux.rs`, `crates/indigo-cli/tests/linux.rs`, `docs/cli-acceptance.md`, `docs/platform-support.md`
- Primary integration lock: linux-runtime
- Outcome: Linux selects only a published native CUDA or CPU path, reports unsupported driver/architecture combinations before mutation, and passes the same setup/lifecycle/restart contract on every advertised architecture.
- Focused validation: `cargo test -p indigo-cli --test linux`; disposable x86_64 and ARM64 CPU completions; CUDA completion and compute-process observation on each advertised GPU architecture; stop/restart state hashes
- Handoff: Record host kernels/architectures, driver, binary/image/model identities, completion and GPU evidence, timings, state hashes, and remove any unqualified auto-selection row.

## HLP-08 — Qualify macOS Intel CPU and Apple Silicon MLX operation

- Status: blocked
- Budget: 5 active hours maximum
- Prerequisites: HLP-05; accessible Intel Mac and Apple Silicon Mac, accepted MLX checkpoint, native Python/MLX prerequisites, and published compatible router/CPU images
- Exact write set: `crates/indigo-cli/src/platform/macos.rs`, `crates/indigo-cli/tests/macos.rs`, `docs/cli-acceptance.md`, `docs/platform-support.md`
- Primary integration lock: macos-runtime
- Outcome: Apple Silicon manages the existing per-instance native MLX peer and ARM64 router while Intel macOS uses the qualified CPU image; both paths share the normal CLI vocabulary and stop only test-owned native/container state.
- Focused validation: `cargo test -p indigo-cli --test macos`; Intel CPU routed completion; Apple Silicon routed stream, structured tool-call/result, default OpenCode selection, browser open, stop/restart state hashes, and native process cleanup
- Handoff: Record macOS/hardware, binary/image/model/toolchain identities, loopback exposure, protocol results, timings, state hashes, and any unsupported Mac combination.

## HLP-09 — Publish verified binaries and per-user installers

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: HLP-06, HLP-07, HLP-08
- Exact write set: `.github/workflows/cli.yml`, `Makefile`, `scripts/install-cli.ps1`, `scripts/install-cli.sh`, `docs/cli-release.md`, `THIRD_PARTY_NOTICES.md`
- Primary integration lock: cli-release
- Outcome: Tagged releases build and test pinned Windows, Linux, and macOS binaries, publish archives, checksums, SBOM/provenance, and offer checksum-verifying per-user installers; no user needs Cargo or administrator access for the default path.
- Focused validation: release-workflow dry run on a test tag; artifact execution of `indigo --version`, `indigo doctor --format json`, and completions on every target; tampered-checksum rejection; clean per-user install/upgrade/uninstall exercises
- Handoff: Record target triples, artifact names/digests, provenance URLs, installer locations, version coupling policy, and rollback steps.

## HLP-10 — Make the CLI the primary documented onboarding path

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: HLP-09
- Exact write set: `README.md`, `docs/getting-started.md`, `docs/environment.md`, `docs/troubleshooting.md`, `docs/platform-support.md`, `.github/CONTRIBUTING.md`, `scripts/configure.ps1`, `scripts/configure.sh`, `tests/configure.sh`
- Primary integration lock: onboarding-documentation
- Outcome: Primary documentation presents install, `indigo setup`, and `indigo start`; infrastructure details move to advanced/maintainer sections, fallback scripts remain behaviorally aligned and clearly secondary, and a fresh-user walkthrough can be completed without Docker vocabulary.
- Focused validation: execute the published README path from clean test-owned state on Windows, Linux, and macOS; `make book`; fallback configuration contract; link and command checks; researcher review of terminology and failure guidance
- Handoff: Preserve final acceptance evidence in durable docs, remove this plan and all portfolio references when every criterion passes, and open separately bounded follow-ups for nonessential package-manager channels or reviewed repair automation.
