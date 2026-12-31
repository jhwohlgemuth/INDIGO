---
type: Plan
title: Build a root-user INDIGO image variant
description: Produce a separately tagged image that runs as root while the nonroot image stays the default.
created: "2026-12-31"
updated: "2026-12-31"
difficulty: medium
impact: medium
package: [indigo]
tags: [container-image, root, os:linux]
status: waiting-on-validation
execution: phased
phase_budget_hours: 5
---

# Build a root-user INDIGO image variant

## Outcome

`make build` produces two images from the same layers: the existing nonroot image and a variant tagged `<version>-root` that runs as UID 0. The nonroot image keeps its tags and remains the default for `docker build .`, Compose, and every Make launch target.

## Current evidence

Reviewed 2026-12-31 UTC against `0abef08`. The owner selected this scope on 2026-12-31.

- Every published target ends with `USER nonroot`; `final` selects `cuda` or `cpu` through `INDIGO_LLAMA_BACKEND`.
- Services resolve state through `HOME`, which the image does not set. Docker derives it from the user, so a plain `--user root` moves it to `/root`, away from the mounted `/home/nonroot` paths and the base image's Miniconda, Jupyter, and Verdaccio files.
- Jupyter refuses to start as root by default. The Notebook base service passes no `--allow-root`. A local JupyterLab run confirmed that `ServerApp.allow_root` in `/etc/jupyter/jupyter_config.json` is honored alongside an explicit `--config`.

The build, Compose overlay, Make targets, CI steps, contract test, and documentation are implemented. `make check` and `make lint` pass locally. The image itself is unverified until hosted CI builds and boots it.

## Boundaries and decisions

- Add one thin `root` stage on top of the selected backend. Do not duplicate the build or change the nonroot stages.
- Keep `/home/nonroot` as `HOME`, so volumes, defaults, and health checks keep one path contract.
- Use a `-root` tag suffix, matching the existing `-cpu` suffix.
- Provide an opt-in Compose overlay that mounts separate `root-*` named volumes, so root-owned files do not enter the nonroot instance's state.
- Do not add privileges, capabilities, or wider port publishing.

## Acceptance criteria

The default image still runs as nonroot. The root image reports UID 0, passes the same content and runtime smoke checks, and is reachable through documented Make and Compose commands. Published `-root` tags exist for the release that includes the change.

# Execution phases

## ROT-01 — Build and verify the root variant

- Status: waiting-on-validation
- Budget: 5 active hours maximum
- Prerequisites: none
- Exact write set: `Dockerfile`, `Makefile`, `compose/root.yaml`, `.github/workflows/container.yml`, `tests/root-image.sh`, `README.md`, `ARCHITECTURE.md`, `.github/CONTRIBUTING.md`
- Primary integration lock: container-image
- Outcome: The build emits a separately tagged root image and hosted CI boots it.
- Focused validation: `make check`; `make lint`; hosted Container workflow running `make image-smoke-root` and `make runtime-smoke` against the root tag
- Handoff: Record the hosted run, remove this phase, and mark ROT-02 ready.

## ROT-02 — Publish and accept the CUDA root image

- Status: planned
- Budget: 5 active hours maximum
- Prerequisites: ROT-01; owner-authorized GHCR push; an NVIDIA host
- Exact write set: GHCR package `jhwohlgemuth/indigo` tags `<version>-root` and `latest-root`; `docs/platform-support.md`
- Primary integration lock: image-release
- Outcome: The release has published root tags with recorded GPU evidence.
- Focused validation: `make image-smoke-root` and one routed completion with `--gpus all` against the published root tag
- Handoff: Record the digest and host evidence in platform documentation, then retire this plan.
