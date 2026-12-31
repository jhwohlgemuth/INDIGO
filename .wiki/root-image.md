---
type: Plan
title: Publish the root-user INDIGO image variant
description: Publish the root image tags and record CUDA evidence; the build itself is implemented and tested on CPU.
created: "2026-12-31"
updated: "2026-12-31"
difficulty: medium
impact: medium
package: [indigo]
tags: [container-image, root, os:linux]
status: blocked
execution: phased
phase_budget_hours: 5
---

# Publish the root-user INDIGO image variant

## Outcome

`make build` produces two images from the same layers: the existing nonroot image and a variant tagged `<version>-root` that runs as UID 0. The nonroot image keeps its tags and remains the default for `docker build .`, Compose, and every Make launch target.

## Current evidence

Reviewed 2026-12-31 UTC against `0abef08`. The owner selected this scope on 2026-12-31.

The `root` build target, Compose overlay, Make targets, CI steps, contract test, and documentation are implemented. [Container run 52981905309](https://github.com/jhwohlgemuth/INDIGO/actions/runs/52981905309) built the CPU variant on 2026-12-31, confirmed UID 0 with `HOME` at `/home/nonroot`, and passed the full runtime smoke test, including Jupyter health and four MCP services. The CUDA variant is unbuilt and no root tag is published.

## Boundaries and decisions

- Add one thin `root` stage on top of the selected backend. Do not duplicate the build or change the nonroot stages.
- Keep `/home/nonroot` as `HOME`, so volumes, defaults, and health checks keep one path contract.
- Use a `-root` tag suffix, matching the existing `-cpu` suffix.
- Provide an opt-in Compose overlay that mounts separate `root-*` named volumes, so root-owned files do not enter the nonroot instance's state.
- Do not add privileges, capabilities, or wider port publishing.

## Acceptance criteria

The default image still runs as nonroot. The root image reports UID 0, passes the same content and runtime smoke checks, and is reachable through documented Make and Compose commands. Published `-root` tags exist for the release that includes the change.

# Execution phases

## ROT-02 — Publish and accept the CUDA root image

- Status: blocked
- Budget: 5 active hours maximum
- Prerequisites: owner-authorized GHCR push; an NVIDIA host
- Exact write set: GHCR package `jhwohlgemuth/indigo` tags `<version>-root` and `latest-root`; `docs/platform-support.md`
- Primary integration lock: image-release
- Outcome: The release has published root tags with recorded GPU evidence.
- Focused validation: `make image-smoke-root` and one routed completion with `--gpus all` against the published root tag
- Handoff: Record the digest and host evidence in platform documentation, then retire this plan.
