#!/usr/bin/env bash
# shellcheck shell=bash
set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/indigo-configure.XXXXXX")"
trap 'rm -rf -- "${fixture}"' EXIT

mkdir -p "${fixture}/repo/scripts" "${fixture}/repo/.indigo/models"
cp "${repository_root}/.env" "${fixture}/repo/.env"
cp "${repository_root}/scripts/check.sh" "${fixture}/repo/scripts/check.sh"
cp "${repository_root}/scripts/configure.sh" "${fixture}/repo/scripts/configure.sh"
printf 'GGUF fixture\n' > "${fixture}/repo/.indigo/models/research-model.Q4_K_M.gguf"

(
    cd "${fixture}/repo"
    bash scripts/configure.sh > "${fixture}/configure.out"
)

environment_file="${fixture}/repo/.env.local"
grep -Fqx 'COMPOSE_PROJECT_NAME=indigo-quickstart' "${environment_file}"
grep -Fqx 'INDIGO_DEFAULT_MODEL=research-model' "${environment_file}"
grep -Fqx 'INDIGO_DEFAULT_MODEL_PATH=/home/nonroot/.models/research-model.Q4_K_M.gguf' "${environment_file}"
grep -Fqx 'LLAMA_ARG_CTX_SIZE=4096' "${environment_file}"
grep -Fqx 'LLAMA_ARG_N_PARALLEL=1' "${environment_file}"
"${fixture}/repo/scripts/check.sh" "${environment_file}" > /dev/null
[[ -d "${fixture}/repo/.indigo/quickstart/workspace" ]]
[[ -d "${fixture}/repo/.indigo/quickstart/llama-swap" ]]
grep -Fq 'INDIGO configuration is ready: .env.local' "${fixture}/configure.out"

set +e
(
    cd "${fixture}/repo"
    bash scripts/configure.sh > /dev/null 2> "${fixture}/existing.err"
)
status=$?
set -e
[[ ${status} -ne 0 ]]
grep -Fq 'already exists; pass --force to replace it' "${fixture}/existing.err"

(
    cd "${fixture}/repo"
    bash scripts/configure.sh --force > /dev/null
)

printf 'GGUF second fixture\n' > "${fixture}/repo/.indigo/models/second.gguf"
set +e
(
    cd "${fixture}/repo"
    bash scripts/configure.sh --force > /dev/null 2> "${fixture}/multiple.err"
)
status=$?
set -e
[[ ${status} -ne 0 ]]
grep -Fq 'more than one GGUF model was found' "${fixture}/multiple.err"

(
    cd "${fixture}/repo"
    bash scripts/configure.sh .indigo/models/second.gguf --output .env.selected
)
grep -Fqx 'INDIGO_DEFAULT_MODEL=second' "${fixture}/repo/.env.selected"

echo 'beginner configuration contract passed'
