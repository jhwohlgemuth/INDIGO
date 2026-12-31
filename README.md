# Isolated Native Development Instance for Generative Operations (INDIGO)

[![Packaged with KitOps](https://img.shields.io/badge/Packaged%20with-KitOps-FFAF52?labelColor=363636)](https://kitops.org)

> A local workshop for agentic software development — local-first, agent native

INDIGO combines a local OpenAI-compatible model router, OpenCode, notebook
services, and optional workspace/context services in one persistent development
environment. Linux inference uses `llama-swap` with `llama.cpp`; Apple Silicon
can opt into a native MLX peer.

## Start here

New users should follow the [verified first-response guide](docs/getting-started.md).
It covers model acquisition, configuration, service readiness, one real chat
completion, and the first OpenCode request.

For a small local trial, download one model and let INDIGO write a private
`.env.local` configuration. No shell variables or tracked files need to be
edited:

```powershell
# Windows
.\scripts\model-download.ps1
.\scripts\configure.ps1
docker compose --env-file .env.local -f compose.yaml -f compose/minimal.yaml up --detach
```

```shell
# Linux or macOS, after downloading one GGUF below .indigo/models
bash scripts/configure.sh
docker compose --env-file .env.local -f compose.yaml -f compose/minimal.yaml up --detach
```

The configuration scripts discover the model when exactly one GGUF is present,
select conservative trial settings, and isolate writable state below
`.indigo/quickstart`. Pass a model path when more than one GGUF is available.

- [Getting started](docs/getting-started.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Platform evidence](docs/platform-support.md)
- [Architecture and trust boundaries](ARCHITECTURE.md)
- [Contributing and verification](.github/CONTRIBUTING.md)

INDIGO does not download a GGUF model automatically. [ACORN](https://acorn.ornl.gov/cli-reference/model-workflows.html)
owns model discovery and acquisition; INDIGO mounts the selected files and
serves the configured path.

## What “ready” means

These checks prove different things. Do not stop at the first green result.

```mermaid
flowchart LR
    Container[Container started] --> Router[Router live]
    Router --> Model[Model usable]
    Model --> Client[Client verified]

    classDef gate fill:#ede9fe,stroke:#5b4bc4,color:#1f2937
    class Container,Router,Model,Client gate
```

| Gate | Check | What it proves |
| --- | --- | --- |
| Container started | `make ps` | The container and supervised services started |
| Router live | `curl http://127.0.0.1:10732/v1/models` | The router is reachable and advertises configured model aliases |
| Model usable | Send a request to `/v1/chat/completions` | The selected weights load and generate a response |

The first model request may take longer because `llama-swap` loads the model on
demand. A healthy container or populated `/v1/models` response is not
model-serving evidence by itself.

## Services

| Service | Purpose | Host endpoint[^ports] |
| --- | --- | --- |
| [llama-swap](https://github.com/mostlygeek/llama-swap) | Local OpenAI-compatible models | `http://127.0.0.1:10732/v1` |
| [code-server](https://github.com/coder/code-server) | Browser IDE | `https://127.0.0.1:1337` |
| [Pinokio](https://github.com/pinokiocomputer/pinokio) | Application manager | `http://127.0.0.1:42000` |
| Pinokio proxy | Stable ingress for dynamic web apps | `http://127.0.0.1:42080` |
| Filesystem (MCP) | Workspace-scoped file operations | `http://127.0.0.1:11002/mcp` |
| Rust Analyzer (MCP) | Rust diagnostics and navigation | `http://127.0.0.1:11003/mcp` |
| [CodeGraph](https://github.com/colbymchenry/codegraph) (MCP) | Per-project code structure and call-flow queries | `http://127.0.0.1:11004/mcp` (opt-in) |
| [Gortex](https://github.com/zzet/gortex) (MCP) | Multi-repository code graph and impact analysis | `http://127.0.0.1:11005/mcp` (opt-in) |

## Deployment choices

| Mode | Command | Notes |
| --- | --- | --- |
| Full Compose | `make up` | Starts the full stack with host-visible workspace, model, and router paths |
| CPU launch | `make up-cpu` | Removes the GPU reservation; the current image still contains CUDA dependencies |
| Docker-managed storage | `make up-isolated` | Replaces the workspace, model, and router bind mounts with named volumes |
| Root user | `make up-root` | Runs the `-root` image as UID 0 with separate named volumes; see [Root-user image](#root-user-image) |
| Minimal | `docker compose -f compose.yaml -f compose/minimal.yaml up -d` | Disables optional workspace and context services |
| Apple Silicon MLX | `make up-mlx` | Runs `mlx-lm` on macOS and the ARM64 INDIGO router in Docker Desktop |

The published image can also run without this repository:

```shell
docker run -dit --name indigo --hostname indigo \
  --gpus all \
  --restart unless-stopped \
  --shm-size 2gb \
  -p 127.0.0.1:10732:10732 \
  -p 127.0.0.1:1337:1337 \
  --volume indigo-models:/home/nonroot/.models \
  --volume indigo-opencode-config:/home/nonroot/.config/opencode \
  --volume indigo-opencode-data:/home/nonroot/.local/share/opencode \
  ghcr.io/jhwohlgemuth/indigo:0.1.4
```

This lean direct-image mode leaves Pinokio and all MCP services off. On a
CPU-only host, omit `--gpus all`; this changes only the
runtime GPU request.

### Root-user image

`make build` also produces a `<version>-root` image that runs every service as
root. Use it only when a tool cannot work as `nonroot`, which already has
passwordless `sudo`. The nonroot image remains the default.

```shell
make build
make up-root
```

`HOME` stays `/home/nonroot`, so paths match the default image. `make up-root`
replaces the running container in the same Compose project and uses its own
named volumes. The workspace, model, and router directories are still shared
with the host, so on Linux new files there belong to root. Add
`compose/isolated.yaml` to avoid that. For the standalone path, use a separate
instance name so the volumes stay separate:

```shell
make run IMAGE_REF=ghcr.io/jhwohlgemuth/indigo:0.1.4-root CONTAINER=indigo-root
```

Agents, notebooks, and MCP tools all gain root inside this container. Do not
combine it with wider port publishing or extra container privileges.

## If you have one inference host

If you have one compatible ARM64 GPU development host, run INDIGO's native
ARM64 CUDA image on that computer. Dante, Vergil, or Sparda can each fill this role.
Keep the checkout, local GGUF files, llama-swap router, OpenCode, and selected
MCP services together on the host. You can work directly on the machine or
connect through SSH or the browser IDE.

```mermaid
flowchart LR
    Agent[OpenCode] --> Router[INDIGO llama-swap router]
    Router --> Model[Selected local model on the ARM64 GPU]
    Agent --> Tools[Local Gortex, CodeGraph and filesystem MCP]
```

The existing single-model CUDA deployment is the starting point. A
multi-model router configuration and matching OpenCode model entries are
planned additions, using persistent user-managed configuration. Choose an
existing model that passes chat and tool-use checks as your daily default.
Keep a larger reasoning model or a coding specialist available for explicit
selection when local artifacts and measured memory allow.

| Stage | Work | Completion evidence |
| --- | --- | --- |
| 1. Qualify the computer | Inventory its GPU, ARM64 environment, free unified memory, model files and hashes. Build or select a verified native CUDA image, configure one baseline model, and run image, runtime, and inference checks. | A routed completion and stream, GPU offload, healthy selected services, and preserved state after restart |
| 2. Add model choices | Create local llama-swap entries and matching OpenCode entries for each qualified model. Use sequential model loading initially and configure workspace MCP services. | Explicit model selection works, swapping releases the previous model's allocations, and an agent completes a tool-result round trip |
| 3. Measure and document limits | Compare daily coding, review, and retrieval tasks. Test cold loads, model switches, cancellation, overload, restart, and a fresh client setup. | Recorded default model, context and concurrency limits, memory headroom, and reproducible recovery commands |

Budget each stage to at most five active hours, with model downloads and
image transfers treated as external prerequisites. Start at 4,096 tokens of
context and one parallel slot. Measure weights, KV cache, runtime buffers,
Notebook services, MCP services, and OS use together before raising limits.
Test memory reclamation across model switches before enabling simultaneous
resident models.

Schedule larger-model reviews and background jobs around interactive work.
For each tested model, record cold-load time, warm time to first token,
generation rate, peak memory, and task correctness. A larger model earns
its place when its measured quality and response time suit the task.
Model size alone does not establish that it fits the complete runtime budget.

Keep the router and browser IDE published on loopback for local use, and
use an authenticated private connection for remote access. On a service
failure, recover the local endpoint and let the user decide whether to retry
a task that may have executed tools.

This path can be completed with any one of the three computers. Its verified
model IDs, hashes, image digest, and operating limits provide the baseline
for adding more hosts later. The
[implementation plan](.wiki/local-model-fleet.md) includes independent
single-computer phases and the three-computer expansion.

## If you have three inference hosts

If you have three compatible ARM64 GPU systems, you can plan an INDIGO setup that
gives your development workspace access to models stored on all three machines. Each inference host serves its own
local models, and an INDIGO router on your development machine provides one
OpenAI-compatible endpoint for model selection.

The following is a deployment and integration roadmap. INDIGO already uses
llama-swap peers for its MLX path; the three-host configuration, fleet-mode
seeding, and OpenCode model catalog described here are planned work.

```mermaid
flowchart LR
    Agent[OpenCode] --> Router[Workspace INDIGO router]
    Agent --> Tools[Workspace Gortex, CodeGraph and filesystem MCP]
    Router --> Interactive[Host 1 — interactive models]
    Router --> Reasoning[Host 2 — larger reasoning models]
    Router --> Throughput[Host 3 — coding and batch models]
```

Keep your checkout and MCP tools with the development workspace. OpenCode
sends inference requests to the selected host, executes approved tool calls
against the workspace, and returns tool results to that model. Use a
CUDA-free CPU image for a gateway whose inference runs remotely, and native
ARM64 CUDA images on the inference hosts.

Start with these provisional roles, then adjust them using measured results:

| Machine | Initial role | Model placement |
| --- | --- | --- |
| Host 1 | Responsive everyday development | An existing, qualified model with good warm response latency |
| Host 2 | Larger reasoning and code review | The best suitable large model already available locally, qualified at bounded context and concurrency |
| Host 3 | Coding throughput and background jobs | An existing coding or general model, with a matching replica where available for secondary interactive use |

A model's weights, KV cache, runtime buffers, and operating system share each
machine's memory budget. Verify installed resources and free memory before
choosing context sizes or resident model combinations. Begin with 4,096
tokens of context and one parallel slot, then measure larger contexts and
additional concurrency.

Implement the setup in the following stages. Each stage has a budget of at
most five active hours; host availability, downloads, and image transfers are
external prerequisites.

| Stage | Work | Evidence required before proceeding |
| --- | --- | --- |
| 1. Inventory | Record each host's architecture, GPU, driver, Docker version, memory, storage, network address, existing services, and model directories. Record model format, quantization, file sizes, SHA-256 hashes, and split-file completeness. | A verified host/model matrix and initial memory budgets |
| 2. Qualify Host 1 | Serve its baseline model through a persistent INDIGO endpoint using a native ARM64 CUDA image. | A real completion, streaming, GPU offload, tool-result continuation where supported, and restart preservation |
| 3. Qualify Host 2 | Establish a baseline endpoint, then test its selected larger model within a measured memory budget. | Successful model loading and generation, peak memory, tested context limits, and restart evidence |
| 4. Qualify Host 3 | Establish its coding or general inference endpoint and test concurrent requests. | Checkable task results, GPU use, and a safe concurrency limit |
| 5. Connect the router | Add explicit llama-swap peers and qualified model lists, using the peer schema supported by INDIGO's pinned version. | Requests reach every host, duplicate model names resolve correctly, and healthy peers remain usable during an outage |
| 6. Connect OpenCode | Add fleet configuration seeding, model choices, a default model, and workspace MCP entries with dedicated persistent state. | A real OpenCode task uses a workspace tool and incorporates its result through a remote model |
| 7. Measure placement | Compare quality, cold loads, warm latency, generation rate, memory, and concurrency using repeatable tasks. | Recorded results determine host roles, defaults, context sizes, and parallel limits |
| 8. Test recovery | Exercise overload, stream cancellation, endpoint loss, interrupted connectivity, and service restart. | Bounded failures, working healthy peers, preserved configuration, and tested recovery and rollback commands |
| 9. Verify onboarding | Follow the documented setup from a fresh client state and publish the final host/model/capability table. | One routed request per inference host, model switching, a workspace tool task, and reproducible launch commands |

Host qualification can proceed independently after inventory. Connect the
shared router after all three endpoints pass their baseline checks.

Give models explicit host-qualified IDs such as
`host-1/gpt-oss-20b-q4km`, exposed to OpenCode as
`indigo/host-1/gpt-oss-20b-q4km`. Assign different IDs to different weights
or quantizations, and advertise capabilities only after testing them. Keep
the workspace endpoint on loopback at `http://127.0.0.1:10732/v1`; connect
host endpoints through authenticated private networking, using a VPN,
tunnel, or TLS as appropriate. Store credentials outside tracked files.

For performance comparisons, use identical prompts and output limits, retain
at least three warm samples, and report medians and ranges. Include a
checkable coding task, structured tool-call/result exchange, long-context
retrieval with a known answer, and a review task with explicit scoring
criteria. Run three simultaneous workloads, one on each inference host, to measure
aggregate capacity through the workspace router.

Keep host/model selection explicit during the initial rollout. Verify each
replica's artifact and API contract before introducing shared aliases or
automatic routing. After a failed stream, let the user select a healthy
route and decide whether to retry a task that may already have executed tools.
Distributed execution of one model across inference hosts is a possible follow-up
after qualifying the interconnect, runtime, checkpoint, and workload.

The [implementation plan](.wiki/local-model-fleet.md) tracks phase
dependencies, file ownership, acceptance criteria, and the current evidence
for the three-host rollout.

## Configuration and persistent state

`.env` is the source of truth for the image version, instance identity, host
ports, and publish address. Validate it after editing:

```shell
make check-env
```

New users should leave `.env` unchanged and generate the ignored `.env.local`
file with `scripts/configure.ps1` or `scripts/configure.sh`. The base file is
the release contract; `.env.local` contains the selected model and conservative
host-specific quick-start settings.

Compose bind-mounts these host-visible paths by default:

- `.indigo/workspace` — code shared with INDIGO and its MCP servers
- `.indigo/models` — local model files
- `.indigo/llama-swap` — generated or user-maintained router configuration

OpenCode, Codex, Pinokio, and Cargo state use named volumes.
First-run router and agent configuration is seeded only when its destination is
absent. Existing user configuration is not replaced on restart.

The fully persistent standalone `make run` path mounts nine instance-named
volumes for the workspace, models, router configuration, OpenCode configuration
and data, Codex, Pinokio, and Cargo. Router configuration uses
`<container>-llama-swap-config` at `/home/nonroot/.config/llama-swap`, so it
survives removing and recreating the container with the same instance name.
See [Backup and restore standalone state](docs/backup-restore.md) for the
credential-safe snapshot, verification, restore, and rollback procedure.

### Upgrading existing instances

Generated instance environments and persisted agent configuration reflect the
release that created them. After upgrading, back up persistent state, then
regenerate each `.env.<name>` file with the offset recorded in its first line:

```shell
scripts/new.sh foo 1000 --force
make check-env ENV_FILE=.env.foo
```

Reapply only optional overrides accepted by `scripts/check.sh`. Reconcile
`~/.config/opencode/opencode.json` and `~/.codex/config.toml` against the
current templates in `config/agents/`, removing MCP entries that are no longer
present. If those files have no user changes to preserve, use a new Compose
project or fresh test-owned configuration volumes to seed current defaults.

### Optional MCP defaults

Full Compose enables Filesystem MCP and Rust Analyzer MCP in the first-run
OpenCode configuration. CodeGraph and Gortex are installed but
disabled until selected with `INDIGO_ENABLE_CODEGRAPH=1` and/or
`INDIGO_ENABLE_GORTEX=1` in `.env` (also used by `make run`); this avoids loading two overlapping code
graph tools into every agent session. Minimal and lean direct-image modes disable
their entries because those services are off. The generated OpenCode file is
user-owned after first start, so switching modes does not rewrite its MCP flags;
update the persisted file manually or start with a fresh test-owned volume.

The pinned Gortex release has a published high-severity issue: repo-local
`.gortex.yaml` transforms can execute commands when a repository is indexed.
Keep Gortex disabled for untrusted repositories until upstream publishes a
patched release; review repository Gortex configuration before indexing it.
Details: [GHSA-ccjq-25j8-m4ph](https://github.com/zzet/gortex/security/advisories/GHSA-ccjq-25j8-m4ph).

## Multiple instances

Create an instance-specific environment with offset ports and separate state:

```shell
scripts/new.sh foo
make up ENV_FILE=.env.foo
```

The generator rejects malformed input, duplicate generated ports, and
out-of-range ports. If `lsof` is available, an already-listening host port
produces a warning but does not prevent the file from being written. Review the
warning or choose another offset before startup; Docker reports any remaining
bind collision when the instance starts.

```shell
scripts/new.sh three 2000
make down ENV_FILE=.env.three
```

## Routine commands

```shell
make ps
make logs
make restart
make down
```

Use `make run` for the published-image path driven by `.env`, or `make start`
for an image-only container with no published ports or mounted state. Add
`GPU=0` to either standalone target to omit the runtime GPU request.

## Host OpenCode configuration

INDIGO-local OpenCode is configured inside the container. Host setup remains
external: ACORN can synchronize downloaded models into a host OpenCode client,
while `config/agents/opencode.host.json` and
`config/agents/codex.host.toml` provide canonical INDIGO MCP templates for
shell-setup tooling. ACORN preserves unrelated client settings and does not
currently synchronize Codex.

## Security

Published ports bind to `127.0.0.1` by default. Setting
`INDIGO_PUBLISH_HOST=0.0.0.0` exposes services whose container listener accepts
remote traffic. Most MCP services do not provide inbound authentication, and
Filesystem MCP can modify the shared workspace. Use remote publishing only on a
trusted network or behind an authenticated, TLS-terminating gateway.

## Development

Before submitting changes:

```shell
make prepare
```

`make check` validates shell contracts and environment files. `make lint`
validates Dockerfiles, YAML, and supported Compose combinations.

Build and preview the documentation book locally with mdBook 0.5.2,
mdbook-mermaid 0.17.0, and mdbook-pikchr 0.2.0:

```shell
cargo install --locked mdbook@0.5.2 mdbook-mermaid@0.17.0 mdbook-pikchr@0.2.0
```

```shell
make book
make book-write
```

GitLab CI validates the book in merge requests and publishes the default
branch through GitLab Pages. After the first successful deployment, find the
site URL under **Deploy > Pages** in the GitLab project.

[^ports]: Every published host port and the publish address can be changed in
    `.env`.
