# Contributing to INDIGO

Use the smallest validation that covers your change, then expand to an image,
service, or inference check when the change crosses that boundary. A green
container or router check does not by itself prove that a model can generate a
completion.

## Prerequisites

- Docker with Compose v2.
- Git and GNU Make.
- `shfmt`, ShellCheck, Hadolint, and `yamllint` for repository checks.
- Bash on Linux/macOS; PowerShell equivalents of the smoke scripts are
  provided for Windows.
- mdBook and the configured Pikchr preprocessor for documentation builds.

## Choose a validation level

### Source, environment, and configuration changes

Run the nonmutating checks for shell, environment, tests, and configuration:

```shell
make check
make lint
```

`make check` checks shell formatting and lint, validates `.env`, runs the shell
test suite, and runs the MLX model unit tests. It does not require a complete
runtime image. `make lint` checks Dockerfiles, YAML, and all supported Compose
configurations. For an environment-only edit, run `make check-env` first.

Use `make format` only when you intend to rewrite shell files or normalize the
files covered by `FORMAT_FILES`. `make prepare` runs formatting, linting, and
checks; inspect the resulting changes before committing.

For a generated instance environment, validate both the base and selected file:

```shell
make check-env ENV_FILE=.env.two
make lint ENV_FILE=.env.two
```

### Documentation changes

Build the book from the repository root:

```shell
make book
```

For iterative local preview, run `make book-write`. If a change adds or renames
a page, also update `docs/src/SUMMARY.md` and check its links and headings.

### Image changes

Build the normal CUDA target or the explicit CPU target, then run image-content
smoke tests:

```shell
make build
make image-smoke
```

`make build` also builds the root-user variant. After changing the `root` stage
or a service, check it too:

```shell
make image-smoke-root
make runtime-smoke IMAGE_REF=ghcr.io/jhwohlgemuth/indigo:VERSION-root
```

```shell
docker build --target cpu --tag indigo:cpu .
make image-smoke IMAGE_REF=indigo:cpu
```

On Windows:

```powershell
docker build --target cpu --tag indigo:windows-cpu .
.\scripts\image-smoke.ps1 indigo:windows-cpu
```

The image smoke test verifies required executables, router defaults, and bundled
documentation. It does not start all supervised services.

### Runtime and MCP changes

After an image build, boot it through `/init` and verify service startup, MCP
initialization and tool discovery, and graceful shutdown:

```shell
make runtime-smoke
```

For an explicit image reference or on Windows:

```shell
bash scripts/runtime-smoke.sh indigo:cpu
```

```powershell
.\scripts\runtime-smoke.ps1 indigo:windows-cpu
```

Runtime smoke does not require a model and therefore does not prove that model
inference works. On failure, inspect the printed container logs and the service
logs below `/etc/services.d/`.

### Model-serving and inference changes

Model serving requires a separate acceptance run. The CPU inference script
verifies a model file's SHA-256, starts a disposable container without a Docker
GPU request, waits for router health, submits a real chat completion, and writes
a JSON evidence report:

```shell
docker build --build-arg INDIGO_LLAMA_BACKEND=cpu --tag indigo:cpu-smoke .
bash scripts/inference-smoke.sh indigo:cpu-smoke \
  /path/to/model.gguf \
  EXPECTED_SHA256 \
  /path/to/report.json
```

On Windows, the PowerShell script computes the model hash and prints its result:

```powershell
.\scripts\inference-smoke.ps1 indigo:windows-cpu C:\path\to\model.gguf
```

The PowerShell script uses the default fixture under `.indigo\models` when the
second argument is omitted. Record the image ID, host architecture, backend,
model hash, assistant response,
and whether GPU inference was actually exercised. The CPU check explicitly
reports GPU inference as unverified. A router `/health` or `/v1/models` response
is not a substitute for a completion.

For GPU-specific changes, build the normal target and repeat the real completion
check with `--gpus all` on the intended host. Capture evidence that the model
process used the GPU, such as device discovery or GPU process output. See the
[platform evidence](docs/platform-support.md) for the recorded acceptance
format.

### Apple Silicon and MLX changes

For the MLX path, validate the model, Compose overlays, image, and native host
bridge separately:

```shell
make mlx-model-check
make image-smoke IMAGE_REF=ghcr.io/jhwohlgemuth/indigo:VERSION-mlx-arm64
make up-mlx
python3 scripts/mlx-acceptance.py
```

Stop the MLX stack with `make down-mlx`. Document when native MLX inference was
used versus a CPU-only or GPU-only image path; those results prove different
things.

## Compose modes and platform-specific changes

Validate every affected launch mode. At minimum, render the corresponding
Compose configuration before starting it:

```shell
docker compose config --quiet
docker compose -f compose.yaml -f compose/cpu.yaml config --quiet
docker compose -f compose.yaml -f compose/isolated.yaml config --quiet
docker compose -f compose.yaml -f compose/mlx.yaml config --quiet
```

Test combined overlays when a change affects their interaction. A build on
Windows, Linux, or macOS is evidence for that platform only; architecture,
GPU backend, VM boundary, and host networking can all change behavior.

## Evidence to include in a pull request

State what changed and list the exact commands run. For image, runtime, or
inference work, include:

- host operating system and architecture;
- Docker version and relevant backend;
- image reference and immutable image ID or digest;
- model path identity and SHA-256 for inference runs;
- whether CPU, CUDA, or MLX inference was exercised;
- relevant response, health, latency, or resource observations; and
- any platform or feature that remains unverified.

Do not commit model files, credentials, generated book output, or disposable
reports containing sensitive paths. Add durable acceptance summaries to the
relevant documentation instead.
