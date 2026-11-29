# CPU model-serving validation

The manual [CPU inference acceptance workflow](../.github/workflows/inference.yml)
builds the current image with `INDIGO_LLAMA_BACKEND=cpu`, then asks its
`llama-swap` router for one real chat completion. The smoke script mounts one
GGUF file read-only into a disposable container, verifies its SHA-256 before
starting, records the image and host identity, and removes the container.
Router health alone does not pass this check. This CPU workflow does not test
GPU inference; a separate native GB10 result is in
[platform evidence](platform-support.md).

## Approved fixtures

The user approved these existing Dante files on 2026-11-29. The workflow
defaults to the 20B file for its bounded acceptance run; the 120B file is an
explicit manual alternative. Both publisher pages identify the models as
Apache 2.0: [Unsloth 20B](https://huggingface.co/unsloth/gpt-oss-20b-GGUF)
and [ggml-org 120B](https://huggingface.co/ggml-org/gpt-oss-120b-GGUF).
The hashes below were computed from Dante's local files, rather than inferred
from their directory names.

| Workflow choice | Dante file | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| `20b` | `/home/o9w/.models/unsloth/gpt-oss-20b-GGUF/gpt-oss-20b-Q4_K_M.gguf` | 11,624,759,488 | `c27536640e410032865dc68781d80a08b98f8db5e93575919af8ccc0568aeb4f` |
| `120b` | `/home/o9w/.models/ggml-org/gpt-oss-120b-GGUF/gpt-oss-120b-MXFP4.gguf` | 63,387,346,208 | `582bd40f6886200101f4c4ed9f25f3fe80cc14c86e9e2b37746cd8904a0c622d` |

## Running the check

The workflow requires a Linux ARM64 GitHub Actions runner with the
`indigo-inference` label, Docker access, and read access to the fixture paths
above. Dante has the files and Docker, but no GitHub Actions runner was
observed on 2026-11-29. Until one is registered, the workflow cannot be
dispatched successfully there.

The focused script can be run directly on a CPU Docker host after building
the image:

```shell
docker build --build-arg INDIGO_LLAMA_BACKEND=cpu -t indigo:cpu-smoke .
bash scripts/inference-smoke.sh indigo:cpu-smoke \
  /home/o9w/.models/unsloth/gpt-oss-20b-GGUF/gpt-oss-20b-Q4_K_M.gguf \
  c27536640e410032865dc68781d80a08b98f8db5e93575919af8ccc0568aeb4f \
  /tmp/indigo-inference-result.json
```

The JSON report contains the completion result, model SHA-256, CPU backend,
host architecture, image ID, and explicit GPU coverage status. The workflow
copies the same evidence into its run summary.

## Local acceptance evidence

On 2026-11-29, Dante (`aarch64`) built the CPU image with the current
Dockerfile defaults (`hf` 2.5.0 and `llama-swap` 277). Its image ID was
`sha256:1a2428f433787719b062e5d369a5c2cd4a64962e6ea1c2f7aa4086cd9aa82f88`.
The script verified the 20B fixture SHA-256 above, requested a routed chat
completion, and received assistant text `READY` with finish reason `stop`
(71 prompt tokens, 28 completion tokens). The report explicitly marks GPU
inference unverified. The 120B fixture was approved but was not run.

The first image reached router health but returned HTTP 500 because
`llama-server` could not load `libssl.so.4`. The final image exposes the
Homebrew OpenSSL runtime path and verifies `llama-server --version` after
cleanup in the Docker build. This local script run proves model serving on
Dante; the GitHub Actions workflow remains unrun until a matching runner is
registered and the changes are available to GitHub.
