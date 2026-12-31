#!/usr/bin/env bash
# shellcheck shell=bash
# The root variant must stay opt-in and keep the nonroot path contract.
set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dockerfile="${repository_root}/Dockerfile"

# An untargeted build uses the last stage, which must select the backend itself.
last_stage="$(grep '^FROM ' "${dockerfile}" | tail -n 1)"
[[ "${last_stage}" == "FROM \${INDIGO_LLAMA_BACKEND} AS final" ]] || {
    echo "default build stage changed: ${last_stage}" >&2
    exit 1
}

stage="$(awk '/^FROM / { selected = ($NF == "root") } selected' "${dockerfile}")"
grep -Fqx "FROM \${INDIGO_LLAMA_BACKEND} AS root" <<< "${stage}"
grep -Fqx 'ENV HOME=/home/nonroot' <<< "${stage}"
grep -Fq '/etc/jupyter/jupyter_config.json' <<< "${stage}"
[[ "$(grep '^USER ' <<< "${stage}" | tail -n 1)" == 'USER root' ]]

build="$(make --no-print-directory --dry-run --directory "${repository_root}" build)"
[[ "$(grep -c 'docker build' <<< "${build}")" -eq 2 ]]
[[ "$(grep -c -- '--target root' <<< "${build}")" -eq 1 ]]

# Every named state volume needs a root counterpart, or the variants share files.
volume_targets() {
    grep -E "^      - $1[a-z-]+:/home/nonroot" "$2" | sed 's/.*://' | sort
}
default_targets="$(volume_targets '' "${repository_root}/compose.yaml")"
root_targets="$(volume_targets 'root-' "${repository_root}/compose/root.yaml")"
[[ "${default_targets}" == "${root_targets}" ]] || {
    echo 'compose/root.yaml does not separate every named state volume' >&2
    exit 1
}

echo 'root image contract passed'
