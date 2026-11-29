# Indigo architecture — Isolated Native Development Instance for Generative Operations

Indigo is an agentic developer environment rather than an agent framework. **Indigo = I**solated **N**ative **D**evelopment **I**nstance for **G**enerative **O**perations — local-first, agents-first, development-focused (formal verification lives in `gold`).
Its default path keeps model execution local while exposing standard APIs to
agents both inside and outside the Compose network.

```pikchr
scale = 0.75
Models: box "Persistent" "models" wid 1.0in ht 0.52in rad 0.08in fill 0xF3F0FF thickness 0
arrow right 0.38in thick color 0x5B4BC4
Router: box "llama-swap" ":10732" wid 1.0in ht 0.52in rad 0.08in fill 0xEDE9FE thickness 0
arrow right 0.38in thick color 0x5B4BC4
Clients: box "OpenCode +" "Codex" wid 1.0in ht 0.52in rad 0.08in fill 0xE0E7FF thickness 0
arrow right 0.38in thick color 0x5B4BC4
Response: circle radius 0.1in fill white thickness 0
circle radius 0.05in fill 0x5B4BC4 thickness 0 at Response
HostConfig: box "shell setup +" "ACORN sync" wid 1.1in ht 0.52in rad 0.08in fill 0xF3E8FF thickness 0 at Clients+(0,0.85in)
arrow from HostConfig.s to Clients.n thick color 0x5B4BC4
MCP: box "Workspace MCPs" "Filesystem + Rust + Graphs" wid 1.65in ht 0.52in rad 0.08in fill 0xF5F3FF thickness 0 at Clients+(0,-0.85in)
arrow from MCP.n to Clients.s thick color 0x5B4BC4
Viking: box "OpenViking" ":1933" wid 1.0in ht 0.52in rad 0.08in fill 0xEDE9FE thickness 0 at Router+(0,-0.85in)
arrow from Router.s to Viking.n thick color 0x5B4BC4
Pinokio: box "Pinokio" ":42000" wid 1.0in ht 0.52in rad 0.08in fill 0xF3F0FF thickness 0 at Models+(0,-1.7in)
Proxy: box "Caddy proxy" ":8080" wid 1.0in ht 0.52in rad 0.08in fill 0xEDE9FE thickness 0 at Router+(0,-1.7in)
Apps: box "Dynamic" "web apps" wid 1.0in ht 0.52in rad 0.08in fill 0xE0E7FF thickness 0 at Clients+(0,-1.7in)
arrow from Pinokio.e to Proxy.w thick color 0x5B4BC4
arrow from Proxy.e to Apps.w thick color 0x5B4BC4
```

## Operating modes

The published image and the full Compose deployment deliberately have different
defaults:

- A direct `docker run` enables inference and the base notebook services. The
  optional Indigo services remain dormant and are omitted from health checks.
- `docker compose up` enables the full-stack services and publishes their ports
  on host loopback. CodeGraph and Gortex remain opt-in. Workspace, model, and
  router-configuration directories are host-visible under `.indigo/` unless
  their paths are overridden.
- `compose.isolated.yaml` replaces those three bind mounts with Docker-managed
  volumes. `compose.cpu.yaml` removes the NVIDIA GPU reservation. The overrides
  are composable.

The default modes use the same image. `INDIGO_ENABLE_INFERENCE`,
`INDIGO_ENABLE_FILESYSTEM`, `INDIGO_ENABLE_RUST_ANALYZER`,
`INDIGO_ENABLE_CODEGRAPH`, `INDIGO_ENABLE_GORTEX`, `INDIGO_ENABLE_OPENVIKING`,
and `INDIGO_ENABLE_PINOKIO` control the optional
service processes and their health obligations.

The opt-in Apple Silicon mode uses a CUDA-free ARM64 image and a native host `mlx-lm` process.
Its separate `llama-swap` configuration declares the host server as a peer reachable through Docker Desktop.
OpenCode still uses the container router on port 10732, with `mlx/default_model` selected initially.

## Service boundaries

- `indigo` owns the workstation, local inference, agent defaults, shared
  workspace/model volumes, and the s6-supervised OpenViking, Pinokio,
  Filesystem MCP, Rust Analyzer MCP, CodeGraph MCP, and Gortex MCP services.
- `/etc/services.d/openviking` runs the pinned Python package and owns its
  configuration, context data, REST API, Studio, and MCP endpoint.
- `/etc/services.d/pinokio` runs the official headless backend at a pinned
  commit. Its managed Caddy process discovers app ports in the same container,
  including apps that bind only to loopback.
- MCP services use Streamable HTTP. Filesystem runs through a pinned
  Supergateway runtime, while Rust Analyzer uses the same gateway with a pinned
  MCP bridge and toolchain against the shared workspace. CodeGraph and Gortex
  use pinned upstream releases behind the same gateway; CodeGraph keeps its
  per-project index in the workspace, while Gortex's shared daemon state lives
  in the persistent `.gortex` home directory. Both are disabled by default and
  do not index the workspace during image build. Formal verification
  (Lean) is provided by the standalone `mcp-lean` service in `jhwohlgemuth/gold`
  (`--profile formal`).

Indigo-local clients reach the integrated MCPs over container loopback. Host
clients use Compose's published loopback ports for the MCP services with
network-facing listeners. OpenViking binds container loopback by default, so
its published port does not provide host access.

Host configuration has two owners. `jhwohlgemuth/my-shell-setup` installs the
host tools and distributes base OpenCode/Codex configuration, including MCP
endpoints. `acorn sync` reconciles ACORN's model inventory into supported host
clients, with OpenCode as Indigo's primary target. Indigo provides
canonical host MCP templates but does not write host dotfiles. ACORN does not
currently configure Codex, so Codex remains owned by the shell setup plus its
Indigo MCP template.

On first start, Indigo renders its bundled `llama-swap` and OpenCode templates
from `INDIGO_DEFAULT_MODEL` and `INDIGO_DEFAULT_MODEL_PATH`. Existing files are
never replaced. This lets a direct image run have useful defaults while keeping
user- or ACORN-managed configuration authoritative.

## Base-image contract

The workstation builds on the explicitly versioned Gold Notebook image and
relies on:

- The `nonroot` user and `/home/nonroot` home directory
- Homebrew at `/home/linuxbrew/.linuxbrew`
- s6-overlay with `/init` as the entrypoint
- The `install_cuda_toolkit` and `cleanup` shell helpers
- code-server, Jupyter, Marimo, and Verdaccio services

`NOTEBOOK_VERSION` remains pinned. A newer base must pass an image build and
runtime health check before becoming the default.

## Inference build contract

llama.cpp is compiled from source with the CUDA backend so the image carries its
own GPU-capable `llama-server`. That build has two obligations beyond producing
the executables. The binaries are dynamically linked against `libllama`,
`libggml`, and `libggml-cuda`, so the shared objects are installed to
`/usr/local/lib` and that directory leads `LD_LIBRARY_PATH`. And because
`GGML_BACKEND_DL` is on, backends are discovered in the directory holding the
executable, so the backend objects are also installed to `/usr/local/bin`;
without them the server starts and then fails the first model load with `no
backends are loaded`. `scripts/build_llama_cpp_from_source.sh` verifies both at
build time, because a build that misses either still produces an image that
starts cleanly and only fails when `llama-swap` tries to serve a model. Router
liveness, for example `llama-swap`'s own `/health` response, is not evidence
that inference works; only a loaded model is.

The Mac image builds a CPU `llama-server` as a fallback and omits CUDA installation.
The host MLX process is managed by INDIGO's opt-in Mac command; the container does not install MLX or attempt to access the Mac GPU directly.

## Networking and trust boundary

Published services bind to host loopback by default. Changing
`INDIGO_PUBLISH_HOST` widens the trust boundary for reachable ports. OpenViking
stays on container loopback until a separate authenticated override changes its
listener. MCP
servers and Pinokio scripts can perform powerful actions, so LAN or internet
exposure requires authentication, TLS, and per-service authorization outside
this development-oriented Compose stack.

Pinokio's proxy hides dynamic ports for HTTP/WebSocket apps; it does not turn
arbitrary TCP/UDP apps into HTTP. Indigo does not publish a general-purpose
dynamic port range, so exceptional non-HTTP services require an explicit port
mapping in the main Compose configuration.

Direct-image documentation follows the same loopback-only rule. The standalone
example publishes inference and the base notebook ports. Optional Indigo
services stay off unless the user opts in to both the service and its host port.

## Instance boundaries

```pikchr
scale = 0.8
Base: box "Base .env" wid 0.95in ht 0.5in rad 0.08in fill 0xF3F0FF thickness 0
arrow right 0.42in thick color 0x5B4BC4
New: box "scripts/new.sh" wid 1.15in ht 0.5in rad 0.08in fill 0xEDE9FE thickness 0
One: box ".env.one" wid 0.95in ht 0.5in rad 0.08in fill 0xE0E7FF thickness 0 at New+(1.7in,0.55in)
Two: box ".env.two" wid 0.95in ht 0.5in rad 0.08in fill 0xF3E8FF thickness 0 at New+(1.7in,-0.55in)
arrow from New.e right 0.3in then up until even with One then to One.w thick color 0x5B4BC4
arrow from New.e right 0.3in then down until even with Two then to Two.w thick color 0x5B4BC4
OneState: box "Ports + state" wid 1.05in ht 0.5in rad 0.08in fill 0xE0E7FF thickness 0 at One+(1.65in,0)
TwoState: box "Ports + state" wid 1.05in ht 0.5in rad 0.08in fill 0xF3E8FF thickness 0 at Two+(1.65in,0)
arrow from One.e to OneState.w thick color 0x5B4BC4
arrow from Two.e to TwoState.w thick color 0x5B4BC4
```

`.env` is the single source of truth for the image tag, host publishing, and
instance identity. `compose.yaml` interpolates those values with `${VAR:?}`
and the Makefile defines no fallbacks, so a missing value fails at the Compose
and Make boundaries instead of producing an empty image reference or port.
`scripts/check.sh` owns the validation contract and runs in `make check`.
Optional behavior knobs are the exception: they keep the defaults baked into
`compose.yaml` and the image.

`scripts/new.sh` derives an instance file from `.env` by adding an
offset to each published port and assigning its own Compose project name,
container hostname, Pinokio domain, and host bind-mount paths under
`.indigo/<name>/`. Compose names the remaining volumes after the project
and the image is shared, so instances separate host ports and persistent state
without duplicating the container contract.

## Log surface contract

Long-running services log their startup state once and stay silent until that
state changes. Repeated polling is not part of the observable log surface. s6
restarts a longrun that exits, so a service that exits on a handled condition
turns into an unbounded log loop; the contract therefore requires services to
block rather than exit while they are waiting, and to bound their own retries
when the dependency they wait on is broken. OpenViking is the case in point: it
waits for `ov.conf` in-process, passes only flags the installed CLI accepts,
binds loopback so `dev` auth mode is usable, and retries a rejected
configuration on an interval instead of letting s6 restart it several times a
second. Default agent config must also be readable by `nonroot`, since
`/etc/indigo/defaults` is seeded by a root-owned one-shot at boot.

## Ownership boundaries

Indigo owns container packaging, CUDA integration, inference supervision,
service topology, persistent paths, container agent defaults, canonical host
MCP templates, and health contracts. [ACORN](https://acorn.ornl.gov) owns model
acquisition and generated OpenCode/model-router entries. The
[`my-shell-setup`](https://github.com/jhwohlgemuth/my-shell-setup) repository owns
host tool installation and base dotfile distribution. Agent frameworks and
coding agents consume these services.
