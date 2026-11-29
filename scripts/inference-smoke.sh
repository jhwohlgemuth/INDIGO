#!/usr/bin/env bash
# Request one routed CPU completion using a disposable INDIGO container.
set -euo pipefail

if (($# != 4)); then
    echo 'usage: inference-smoke.sh IMAGE_REF MODEL_FILE EXPECTED_SHA256 REPORT_JSON' >&2
    exit 2
fi

image_ref="$1"
model_file="$2"
expected_sha="$3"
report_file="$4"
container="indigo-inference-smoke-$$"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/indigo-inference-smoke.XXXXXX")"
started=0

cleanup() {
    local status=$?
    trap - EXIT
    if ((started)); then
        if ((status != 0)); then
            docker logs --tail 100 "${container}" >&2 || true
        fi
        docker rm --force "${container}" > /dev/null 2>&1 || true
    fi
    rm -rf -- "${fixture}"
    exit "${status}"
}
trap cleanup EXIT

[[ -f "${model_file}" && -r "${model_file}" ]] || {
    echo "model fixture is not readable: ${model_file}" >&2
    exit 1
}
[[ "${expected_sha}" =~ ^[0-9a-f]{64}$ ]] || {
    echo 'expected model SHA-256 must be 64 lowercase hex characters' >&2
    exit 2
}
actual_sha="$(sha256sum "${model_file}" | awk '{ print $1 }')"
[[ "${actual_sha}" == "${expected_sha}" ]] || {
    echo "model fixture checksum mismatch: ${model_file}" >&2
    exit 1
}
image_id="$(docker image inspect --format '{{.Id}}' "${image_ref}")"

docker run --detach \
    --name "${container}" \
    --network none \
    --shm-size 1gb \
    --env INDIGO_ENABLE_INFERENCE=1 \
    --env INDIGO_ENABLE_FILESYSTEM=0 \
    --env INDIGO_ENABLE_RUST_ANALYZER=0 \
    --env INDIGO_ENABLE_OPENVIKING=0 \
    --env INDIGO_ENABLE_PINOKIO=0 \
    --env INDIGO_DEFAULT_MODEL=fixture \
    --env INDIGO_DEFAULT_MODEL_PATH=/home/nonroot/.models/fixture.gguf \
    --env LLAMA_ARG_CTX_SIZE=4096 \
    --env LLAMA_ARG_N_PARALLEL=1 \
    --env LLAMA_ARG_BATCH=512 \
    --env LLAMA_ARG_UBATCH=512 \
    --mount "type=bind,source=${model_file},target=/home/nonroot/.models/fixture.gguf,readonly" \
    "${image_ref}" sleep infinity > /dev/null
started=1

deadline=$((SECONDS + 120))
until docker exec "${container}" curl --fail --silent --max-time 3 \
    http://127.0.0.1:10732/health > /dev/null 2>&1; do
    if [[ "$(docker inspect --format '{{.State.Running}}' "${container}")" != true ]]; then
        echo 'inference container exited before router health' >&2
        exit 1
    fi
    if ((SECONDS >= deadline)); then
        echo 'inference router did not become healthy within 120 seconds' >&2
        exit 1
    fi
    sleep 3
done

if ! docker exec "${container}" curl --fail-with-body --silent --show-error \
    --max-time 600 \
    --header 'Content-Type: application/json' \
    --data '{"model":"fixture","messages":[{"role":"user","content":"Reply with READY."}],"max_tokens":512,"temperature":0}' \
    http://127.0.0.1:10732/v1/chat/completions > "${fixture}/response.json"; then
    echo 'routed completion failed; response body follows:' >&2
    head -c 1000 "${fixture}/response.json" >&2
    echo >&2
    exit 1
fi

python3 - "${fixture}/response.json" "${report_file}" "${model_file}" \
    "${actual_sha}" "${image_id}" << 'PY'
import datetime
import json
import os
import platform
import sys

response_path, report_path, model_path, model_sha, image_id = sys.argv[1:]
with open(response_path, encoding="utf-8") as stream:
    response = json.load(stream)
choice = response["choices"][0]
message = choice["message"]
content = message.get("content")
if not isinstance(content, str) or not content.strip():
    raise SystemExit("completion response has no assistant text")
report = {
    "status": "passed",
    "timestamp_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "backend": "llama.cpp CPU (no Docker GPU request)",
    "host": platform.node(),
    "architecture": platform.machine(),
    "model_file": os.path.basename(model_path),
    "model_sha256": model_sha,
    "image_id": image_id,
    "finish_reason": choice.get("finish_reason"),
    "usage": response.get("usage"),
    "assistant_text": content,
    "gpu_inference": "unverified",
}
with open(report_path, "w", encoding="utf-8") as stream:
    json.dump(report, stream, indent=2)
    stream.write("\n")
print(f"CPU completion passed: {report['model_file']} sha256:{model_sha}")
print(f"Assistant text: {content[:200]!r}")
PY
