---
type: Plan
title: Use local models on one or three ARM64 GPU hosts
description: Qualify one self-contained ARM64 development host or three independent model endpoints with a workspace-local INDIGO gateway, measured limits, and recoverable operations.
created: "2026-11-29"
updated: "2026-12-22"
difficulty: high
impact: high
package: [indigo]
tags: [local-inference, arm64, gpu, single-host, multi-host, os:linux, os:windows]
status: ready
execution: phased
phase_budget_hours: 5
---

# Use local models on one or three ARM64 GPU hosts

## Current evidence

Reviewed 2026-12-22 UTC against checkout `fee79cc`, recent history, and the current README roadmap. No product implementation changed after `f252803`. The user identifies all three computers as compatible ARM64 GPU development systems. Actual installed resources, operating systems, free storage, model directories, and network connectivity require inventory. This review inspected repository evidence and did not connect to the three hosts.

Dante already has recorded Linux ARM64 CPU and CUDA image acceptance, a routed 20B completion, and a GPU compute-process observation. Its approved GGUF files are GPT-OSS 20B Q4_K_M (11,624,759,488 bytes) and GPT-OSS 120B MXFP4 (63,387,346,208 bytes). The 120B file has a recorded hash but remains unqualified for serving. Vergil and Sparda model paths, installed software, and runtime behavior remain unverified. [Platform evidence](../docs/platform-support.md) and [approved fixture paths and hashes](../docs/inference-validation.md) are the baseline.

INDIGO pins llama-swap 281 and llama.cpp revision `8642541b255bfb5dc39cd351a178be09013a55d6`. The MLX configuration already uses explicit peers, and first-run seeding preserves existing router and OpenCode files. The seeder currently accepts only `llama` and `mlx` modes. The current default client template declares one model. A fleet mode requires configuration and client integration work. Inspect `config/llama-swap/mlx.yaml`, `config/agents/opencode.json`, and `rootfs/etc/cont-init.d/20-indigo-agent-config` during implementation.

The operator-managed single-host examples, fleet overlay/templates, acceptance probe, and host qualification documents named below are absent. The README contains a roadmap, so these phases remain implementation/qualification work. Large-model qualification is isolated in FLT-10 after Vergil's baseline endpoint to keep those outcomes independently bounded.

Upstream documents qualified peer IDs and explicit model lists. Validate the proposed subset against installed version 281 before committing configuration. The moving upstream example includes additional routing features whose availability in 281 must be checked separately. [Upstream peer configuration](https://github.com/mostlygeek/llama-swap/blob/main/docs/config.example.yaml)

## One-computer path

Choose any one of Dante, Vergil, or Sparda and complete SGL-01 through SGL-03 independently of the fleet phases. The selected inference host runs the native ARM64 CUDA INDIGO image, local model files, router, OpenCode, development checkout, and selected MCP services. Direct terminal use, SSH, or the browser IDE provides access to that one computer.

```mermaid
flowchart LR
    Agent[OpenCode] --> Router[Local INDIGO router]
    Router --> Model[Selected local GGUF on ARM64 GPU]
    Agent --> Tools[Local workspace MCP services]
```

Use the existing single-model configuration to establish a baseline. Then qualify an operator-managed local multi-model router configuration and matching OpenCode model entries. Keep the existing `llama` router mode and persist the user-managed files. A daily general/coding model and an optional larger reasoning model are candidate roles whose actual weights come from the selected host's inventory.

Start with one loaded model, one parallel slot, and 4K context. Qualify sequential swapping against pinned llama-swap 281, including GPU memory release and cold-load latency. Increase context, concurrency, or simultaneous model residency only after measuring the complete host budget. Include the checkout's MCP indexing load, Notebook services, KV cache, runtime buffers, and OS reserve. Schedule larger-model reviews and batch work around interactive use.

Use local model IDs such as `gpt-oss-20b-q4km`, selected in OpenCode as `indigo/gpt-oss-20b-q4km`. Record a mapping to later fleet IDs such as `dante/gpt-oss-20b-q4km` if expanding. The single-host completion gate covers that selected computer, a usable daily model, model selection for additional qualified files, workspace tool use, and local recovery. Fleet acceptance remains a separate expansion outcome.

## Three-computer topology

```mermaid
flowchart LR
    Client[OpenCode and other clients] --> Gateway[Workspace-local INDIGO router]
    Client --> Tools[Workspace-local Gortex, CodeGraph and filesystem MCP]
    Gateway --> Dante[Dante INDIGO and local GGUF files]
    Gateway --> Vergil[Vergil INDIGO and local GGUF files]
    Gateway --> Sparda[Sparda INDIGO and local GGUF files]
```

The client uses `http://127.0.0.1:10732/v1` on its development host. Its router forwards inference over the private network to a model-serving INDIGO instance on each inference host. Each inference host owns its local model files and GPU lifecycle. Each developer workspace keeps its own MCP services and working tree. Model-generated tool calls return to the workspace's agent, which executes approved tools against that workspace. Tool results sent back to the selected model travel to its inference host.

Use a CUDA-free CPU image for the workspace gateway where GPU inference is entirely remote. Use the native ARM64 CUDA image on all three inference servers. Reuse a verified ARM64 image digest across the three machines after compatibility checks. The existing minimal preset disables auxiliary MCP services but retains Notebook base services, so include their memory cost in host measurements.

All three host routers serve their local models. Only workspace gateways aggregate peers. This gives every workspace access to all hosts and allows direct use of a surviving host during gateway maintenance.

## Initial placement to test

| Host | Tentative responsibility | Initial model selection | Evidence required |
| --- | --- | --- | --- |
| Dante | Daily interactive endpoint and known-good baseline | Existing GPT-OSS 20B Q4_K_M | Reproduce accepted completion, stream, and tool-result exchange with measured latency |
| Vergil | Larger-model reasoning and review endpoint | Existing suitable large model, with GPT-OSS 120B MXFP4 a candidate if already present | Inventory confirms complete local artifact; bounded context, GPU serving, peak memory, and tool protocol pass |
| Sparda | Coding throughput, parallel jobs, and secondary interactive capacity | Best existing coding or general model identified by inventory | Coding/tool suite and concurrent-request measurements; qualify a baseline replica if a matching file already exists |

These are starting assignments. Final defaults follow quality and latency results. A model present on several hosts becomes several individually tested routes. Distinct weights or quantizations receive distinct IDs. Retain a small verified fixture on each host for quick diagnostics when already available. Copying or acquiring additional weights becomes a separate explicit implementation decision after inventory.

## Model and endpoint contract

1. Record host name, private address, OS, `uname -m`, GPU/driver, toolkit, Docker versions, total and free unified memory, storage, model roots, and network link. Separate shared system memory from any dedicated-memory assumptions. Record an explicit ARM64 image platform.
2. Inventory existing artifacts with publisher/revision when known, path, format, quantization, bytes, SHA-256, split-file completeness, and optional projector/tokenizer files. Hash identical artifacts per host. Never infer artifact identity from a directory name.
3. Record each served model ID, actual upstream ID, host, backend/image digest, context, output limit, parallel slots, batch sizes, GPU offload, loading deadline, and observed memory high-water mark. Classify chat, coding, tool calling, embeddings, and multimodal capabilities only after the relevant endpoint passes. Existing non-GGUF artifacts require backend qualification before advertising a route.
4. Start at 4,096 tokens of context and one parallel slot, then measure 8K and 16K where model limits and memory allow. Account for weights, KV cache, runtime buffers, base services, and OS headroom. For each host, approve concurrent resident models only after combined-load measurement. Keep a measured reserve and stop a trial before memory pressure destabilizes the host.
5. Preserve stable qualified IDs such as `dante/gpt-oss-20b-q4km`, with a client-facing OpenCode ID such as `indigo/dante/gpt-oss-20b-q4km`. Resolve the peer prefix exactly once and test duplicate upstream IDs across two hosts. Use an explicit allowlist of qualified models.
6. Publish each host endpoint on a selected private interface with authenticated access and a verified encrypted path when the network requires it. Prefer an existing private VPN; otherwise validate a tunnel or TLS endpoint before use. Restrict backend/admin access to the intended clients. Keep workspace publishing on loopback and store credentials outside tracked files.

## Boundaries and decisions

- Start with independent per-host inference and explicit model selection. Each request goes to one qualified host/model route. Benchmark three simultaneous workloads to demonstrate aggregate capacity.
- Distributed model execution across GPU hosts is a separate possible follow-up. It needs a measured high-speed network topology, compatible runtime, checkpoint format, and a workload that benefits. The current plan's memory budgets apply separately to each host.
- Reuse llama-swap peers, local GGUF mounts, image targets, startup preservation, and the fixed internal port 10732. Introduce a `fleet` router mode and dedicated fleet state so users can opt into aggregation.
- Reuse existing weights. Each host mounts its model directory read-only. Record the exact artifact selected for each role. Keep endpoints usable individually while adding the workspace gateway.
- Keep client selection explicit initially. Any later shared alias, replica selection, or automatic failover needs a version-281 capability check, identical-contract policy, and failure tests before introduction. Failed streaming responses surface an error so the user can choose a healthy route. Agent tool execution is not automatically replayed.
- Qualify structured tool calls using the actual pinned llama.cpp server and each checkpoint. Record reasoning-channel handling, streamed tool-call assembly, tool IDs, and tool-result continuation. A simple `READY` response establishes the first gate only.
- Register only passing models in OpenCode. Gortex, CodeGraph, and filesystem MCP operate on the developer's workspace. Enabling those tools on an inference host requires a separate intentional workspace configuration.

## Dependencies

The one-computer path needs read access, local model files, and permission for test-owned runtime resources on the selected inference host. SGL-01 has no prerequisite involving the other hosts or the fleet gateway. SGL-02 and SGL-03 follow in order. Reuse its durable evidence during fleet inventory and host qualification where the artifact, image, and configuration still match.

Inventory needs read access to all three hosts and their model roots. Qualification needs permission for test-owned containers, ports, GPU use, and image storage. Private connectivity and credentials must be available before cross-host acceptance. Downloads, image transfers, and host availability are prerequisites outside active phase time. TST-03, EFF-03, and Uzu qualification can continue independently when their own prerequisites are met.

## Acceptance criteria

### One computer

- The selected host has verified artifact hashes, an ARM64 CUDA image identity, image/runtime smoke evidence, routed completion and streaming, GPU offload evidence, and a default OpenCode model.
- At least one selected model completes a workspace MCP tool-call/result round trip. Additional advertised model capabilities pass their own contract checks.
- When at least two suitable local models are available, explicit model switching passes and measured memory is reclaimed before loading the next model. If only one qualifying model is available, record multi-model validation as pending until another is available.
- Cold loads, memory peaks, safe context/concurrency, interruption recovery, restart preservation, and fresh-client onboarding are documented. Local endpoint failure produces a bounded error and a tested recovery procedure.

### Three computers

- Every inference host has at least one local model with a recorded hash, ARM64 image/backend identity, passing routed completion, streaming, GPU-use evidence, and shutdown/restart test.
- The workspace endpoint lists and serves qualified models from all three hosts; each response can be traced to its selected host and artifact.
- At least one qualified tool-capable model completes an OpenCode task using a workspace-local MCP tool and a final answer incorporating its result. Verify tool contracts per additional model before marking it tool-capable.
- Three concurrent requests, one per host, pass with bounded latency and measured memory. Overload on one host and removal of one peer leave healthy peers usable.
- Reboot recovery, artifact/config persistence, client credentials, and rollback commands are documented. Host operations preserve pre-existing model files, containers, services, and workspace state.
- The role/default table includes measured results, context/concurrency limits, remaining failures, and reproducible launch commands. Finish with user documentation and prune this plan when all phases pass.

## Validation and measurements

Run image and full runtime smoke for the chosen native ARM64 image, then per-host inference acceptance with local artifact hashes. For every promoted host/model pair, verify model discovery, completion, streaming termination, and GPU offload. For every promoted capability, test its API contract.

Use the same prompts and requested output lengths for comparisons. Record cold load, warm time to first token, prompt evaluation rate, generation rate, end-to-end latency, peak host memory, GPU activity, and failures. Run at least three warm repetitions per comparison, retain raw samples, and report medians and ranges. Use a short prompt and a representative repository-context prompt at a fixed context size. Test one and two simultaneous requests on each host before raising its concurrency limit. Measure all three hosts together and include the gateway path in timing.

Use a small coding task with an independently checkable result, a structured tool call/result task, a long-context retrieval task with a known answer, and an explanation/review task scored against explicit criteria. Label any model/quantization differences. Test streaming cancellation, endpoint timeout, one host stopped, bad credentials, alias collisions, and config restart without overwrite. Attribute failures to the backend, gateway, transport, or client using correlated request IDs.

# Execution phases

## SGL-01 — Qualify one self-contained development host

- Status: ready
- Budget: 5 active hours maximum
- Prerequisites: access to any one of Dante, Vergil, or Sparda and a suitable existing local GGUF
- Exact write set: test-owned INDIGO service and persistent model/router/workspace mounts on the selected inference host; `docs/local-model-single-host.md`
- Primary integration lock: single-host-runtime
- Outcome: Inventory the selected machine and local artifacts, record a native ARM64 image digest, and establish one baseline model using the existing CUDA deployment. Include an explicit memory budget for local development services.
- Focused validation: Existing image and runtime smoke checks, verified GGUF hash, real completion and stream, GPU offload, selected service health, shutdown, and restart preservation. Record exact launch commands and artifact paths.
- Handoff: Release SGL-02 with a working local endpoint and verified model/image identity. Keep the other hosts outside this phase's prerequisites.

## SGL-02 — Select local models and use workspace tools

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: SGL-01; a qualified tool-capable model and at least two suitable local artifacts for model-switch validation
- Exact write set: `config/llama-swap/single-host.example.yaml`, `config/agents/opencode.single-host.example.json`, `docs/local-model-single-host.md`; test-owned persistent configuration on the selected inference host
- Primary integration lock: single-host-model-selection
- Outcome: Provide operator-managed local model and client examples with explicit default selection, one model loaded at a time, and workspace-local MCP entries. Document installing examples into persistent state while preserving existing user configuration.
- Focused validation: Pinned router schema, IDs from model discovery, explicit client model switching, GPU memory reclamation, cold loads, cancellation, restart persistence, and an actual MCP tool-call/result task. Verify both models independently before advertising them.
- Handoff: Record selected model roles and capability limits. If a second suitable artifact is unavailable, retain this phase with the exact missing prerequisite while preserving the completed baseline.

## SGL-03 — Measure one-host limits and finish standalone acceptance

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: SGL-02 and a maintenance window for the test-owned local service
- Exact write set: `docs/local-model-single-host.md`, `README.md`, `docs/platform-support.md`, `.wiki/local-model-fleet.md`, `.wiki/index.md`, `.wiki/plan-network.md`, `.wiki/parallel-execution.md`; test-owned service on the selected inference host
- Primary integration lock: single-host-acceptance
- Outcome: Publish measured defaults and context/concurrency limits, model-switch latency, resource headroom, batch scheduling guidance, and local recovery commands. Close the one-computer path independently while preserving remaining fleet work.
- Focused validation: Three warm samples per selected task/model, cold-load and switch trials, one/two request behavior, stream cancellation, overload, service restart, and fresh-client onboarding with a workspace MCP task. Record task correctness and peak memory.
- Handoff: Remove completed single-host phases after preserving evidence. Reuse that evidence for later fleet qualification, rechecking any changed artifacts or configuration.

## FLT-01 — Inventory the three hosts and choose the initial model matrix

- Status: ready
- Budget: 5 active hours maximum
- Prerequisites: read access to Dante, Vergil, Sparda, and their model roots
- Exact write set: `docs/local-model-fleet.md`; read-only inspection of Dante, Vergil, and Sparda
- Primary integration lock: fleet-inventory
- Outcome: Record actual hardware/network/software, artifact hashes, existing servers, proposed port ownership, per-host baseline model, and large-model candidate. Define a runnable native ARM64 build/transfer path and measured memory budgets. Confirm which credentials/connectivity can be reused.
- Focused validation: Reconcile file counts and split artifacts, check known Dante fixture hashes, verify GPU/container access and workspace-to-host connectivity, and confirm an existing local file supports each proposed baseline. Mark unsupported formats explicitly.
- Handoff: The inventory and model matrix release the three host qualification phases. Missing host access blocks only that host's phase. Record new artifact acquisition needs separately.

## FLT-02 — Qualify Dante as a persistent model endpoint

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: FLT-01 and the chosen image available on Dante
- Exact write set: test-owned INDIGO service, router configuration, and restart policy on Dante; `docs/local-model-dante.md`
- Primary integration lock: fleet-dante
- Outcome: Serve the existing approved 20B file through a persistent private endpoint with a bounded resource profile and restart procedure. Retain existing Dante services and models.
- Focused validation: Hash, GPU offload, completion, streaming, tool-result continuation, authenticated reachability from the workspace, one service restart, and release of GPU resources after stopping the test-owned service.
- Handoff: Record endpoint, model ID, image digest, tested capabilities, resource limits, and exact start/stop commands. Publish only passing capabilities to the fleet inventory.

## FLT-03 — Qualify Vergil as an independent model endpoint

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: FLT-01 and the chosen image and local baseline model available on Vergil
- Exact write set: test-owned INDIGO service, router configuration, and restart policy on Vergil; `docs/local-model-vergil.md`
- Primary integration lock: fleet-vergil
- Outcome: Serve one qualified local baseline on Vergil with recorded capabilities and resource limits.
- Focused validation: Baseline hash/GPU/stream/tool checks, cold-load and peak-memory observation, authenticated remote request, and restart.
- Handoff: Record passing baseline evidence. Release FLT-10 when a complete suitable large-model artifact is available locally.

## FLT-10 — Qualify Vergil's larger-model candidate

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: FLT-03; a complete local large-model candidate selected during inventory and an available resource window on Vergil
- Exact write set: test-owned model service/configuration on Vergil; `docs/local-model-vergil.md`
- Primary integration lock: fleet-vergil
- Outcome: Establish whether the candidate supports the intended reasoning/review role within the measured memory budget and pinned backend. Preserve a supported or rejected verdict with evidence.
- Focused validation: Artifact hash and split completeness, 4K single-slot load, completion, streaming/tool protocol where supported, peak memory reserve, shutdown/reclamation, and restart. Record a rejected candidate without promoting it to the client catalog.
- Handoff: Release a qualified candidate to FLT-07 or retain the baseline with documented candidate limits. Any required runtime repair is a new bounded phase.

## FLT-04 — Qualify Sparda as an independent model endpoint

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: FLT-01 and the chosen image and local baseline model available on Sparda
- Exact write set: test-owned INDIGO service, router configuration, and restart policy on Sparda; `docs/local-model-sparda.md`
- Primary integration lock: fleet-sparda
- Outcome: Serve Sparda's selected existing model with a repeatable coding or general inference profile and measured single-request behavior.
- Focused validation: Hash/GPU/stream/tool checks, a checkable coding task where supported, authenticated workspace request, restart preservation, and controlled two-request behavior.
- Handoff: Record endpoint, image, model identity, capability results, and safe concurrency. A matching replica is eligible only after its complete artifact and contract are verified.

## FLT-05 — Expose all qualified endpoints through a workspace gateway

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: FLT-02, FLT-03, FLT-04; verified version-281 peer schema and private transport
- Exact write set: `config/llama-swap/fleet.example.yaml`, `compose/fleet.yaml`, `docs/local-model-fleet.md`
- Primary integration lock: fleet-gateway
- Outcome: Add an opt-in CPU gateway overlay with testable explicit peers/model IDs and isolated router state. An operator-managed fleet config works with the current image before first-run seeding automation lands. Publish the local endpoint on loopback and use each host's qualified transport/address.
- Focused validation: Compose rendering, actual container-to-host connectivity, three model listings and routed requests, duplicate model IDs on separate peers, credential failure, gateway restart, and one peer stopped while the remaining two serve requests.
- Handoff: Record a tested minimal config and commands, plus the exact peer/schema subset supported by 281. Any required dependency upgrade becomes a separate repair phase.

## FLT-06 — Make fleet selection usable from OpenCode

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: FLT-05 and a verified complete tool-call/result contract on at least one model
- Exact write set: `config/agents/opencode.fleet.json`, `rootfs/etc/cont-init.d/20-indigo-agent-config`, `Dockerfile`, `compose/fleet.yaml`, `tests/agent-defaults.sh`, `tests/config-seeding.sh`, `docs/local-model-fleet.md`
- Primary integration lock: router-config-seeding
- Outcome: Add opt-in fleet-mode seeding with dedicated router/client state, qualified OpenCode model entries, explicit default selection, and workspace-local MCP entries. Ship the templates in both image targets and preserve user-owned configuration during restart and concurrent first startup.
- Focused validation: Existing seeding/default tests plus regression cases for fleet first boot, two simultaneous seeders, preserved existing config, malformed mode/config, optional MCP flags, and mode switching. Verify default OpenCode selection and an actual workspace MCP tool-result round trip through a fleet model.
- Handoff: Document one copy/paste launch sequence and model switching from the client. Reconcile shared seeder/image writes with any active Uzu work before execution.

## FLT-07 — Measure placement and simultaneous use of all three hosts

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: FLT-06, FLT-10, and all three qualified endpoints available
- Exact write set: `scripts/fleet-acceptance.py`, `docs/local-model-fleet-benchmarks.md`
- Primary integration lock: fleet-benchmarks
- Outcome: Produce repeatable JSON evidence and a measured role/default recommendation using the task and latency matrix above. The probe uses the gateway and host-qualified IDs, records artifact identity, and caps request sizes/timeouts. Finalize which host handles interactive work, larger reasoning, and throughput.
- Focused validation: Three warm repetitions per selected comparison, bounded cold loads, one/two request trials, and three simultaneous jobs across hosts. Verify task outputs and memory reserve; separate unsupported tool capability from text-generation performance.
- Handoff: Publish samples, medians/ranges, selected context/parallel limits, and role assignments. Any candidate that fails remains excluded from client defaults.

## FLT-08 — Verify fleet recovery and observable failures

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: FLT-07 and an agreed host maintenance window
- Exact write set: test-owned services on Dante, Vergil, Sparda, and the workspace gateway; `docs/local-model-fleet-operations.md`
- Primary integration lock: fleet-operations
- Outcome: Establish bounded overload/failure behavior, per-host recovery, and a manual route-switch procedure with model identity visible to the user. Record request/host/model correlation and practical memory/queue alerts using existing service logs and host tools.
- Focused validation: Stop one test-owned endpoint, cancel a stream, exceed the chosen concurrency, interrupt a private transport, restart gateway and host services, and verify healthy-host availability and persisted hashes/config. Validate one inference host reboot/recovery at a time with host-owner authorization and confirm rollback to the previous config/image.
- Handoff: Publish tested operational commands, expected errors/timeouts, and known limits. Create a new bounded phase for any unresolved recovery defect.

## FLT-09 — Close fleet acceptance and reconcile the portfolio

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: FLT-08 and durable evidence for all acceptance criteria
- Exact write set: `docs/local-model-fleet.md`, `docs/getting-started.md`, `docs/platform-support.md`, `.wiki/local-model-fleet.md`, `.wiki/index.md`, `.wiki/plan-network.md`, `.wiki/parallel-execution.md`
- Primary integration lock: planning-portfolio
- Outcome: Verify onboarding from a fresh client state, publish final host/model/capability/limit tables and evidence links, and retire this plan when all gates pass.
- Focused validation: Follow documented commands from Windows PowerShell with the CPU gateway image, serve one request on every inference host, switch models, complete the workspace MCP task, and run wiki validation plus whitespace checks. Compare the final architecture with the measured evidence.
- Handoff: Keep remaining fleet work as explicit bounded phases if acceptance is incomplete. Maintain TST-03 as its separate CPU CI outcome; inventory may identify a suitable runner host without coupling fleet serving to CI registration.
