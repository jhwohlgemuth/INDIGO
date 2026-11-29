# Verify one routed completion from a disposable CPU container on Windows.
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string] $ImageRef,
    [string] $ModelFile
)

$ErrorActionPreference = 'Stop'
if (-not $ModelFile) {
    $ModelFile = Join-Path (Split-Path $PSScriptRoot -Parent) '.indigo/models/qwen2.5-0.5b-instruct-q4_k_m.gguf'
}
$model = (Get-Item -LiteralPath $ModelFile -ErrorAction Stop).FullName
if ($model -notlike '*.gguf') { throw 'ModelFile must be a GGUF file.' }
$sha = (Get-FileHash -LiteralPath $model -Algorithm SHA256).Hash.ToLowerInvariant()
$container = "indigo-inference-smoke-$PID"
$started = $false

try {
    $null = docker run --detach --name $container --network none --shm-size 1gb `
        --env INDIGO_ENABLE_INFERENCE=1 `
        --env INDIGO_ENABLE_FILESYSTEM=0 `
        --env INDIGO_ENABLE_RUST_ANALYZER=0 `
        --env INDIGO_ENABLE_CODEGRAPH=0 `
        --env INDIGO_ENABLE_GORTEX=0 `
        --env INDIGO_ENABLE_OPENVIKING=0 `
        --env INDIGO_ENABLE_PINOKIO=0 `
        --env INDIGO_DEFAULT_MODEL=fixture `
        --env INDIGO_DEFAULT_MODEL_PATH=/home/nonroot/.models/fixture.gguf `
        --env LLAMA_ARG_CTX_SIZE=4096 `
        --env LLAMA_ARG_N_PARALLEL=1 `
        --env LLAMA_ARG_BATCH=512 `
        --env LLAMA_ARG_UBATCH=512 `
        --mount "type=bind,source=$model,target=/home/nonroot/.models/fixture.gguf,readonly" `
        $ImageRef sleep infinity
    if ($LASTEXITCODE -ne 0) { throw "Could not start $ImageRef" }
    $started = $true

    $deadline = (Get-Date).AddSeconds(120)
    $ready = $false
    while ((Get-Date) -lt $deadline) {
        docker exec $container curl --fail --silent --max-time 3 `
            http://127.0.0.1:10732/health *> $null
        if ($LASTEXITCODE -eq 0) { $ready = $true; break }
        $running = docker inspect --format '{{.State.Running}}' $container
        if ($LASTEXITCODE -ne 0 -or $running -ne 'true') {
            throw 'Inference container exited before router health.'
        }
        Start-Sleep -Seconds 3
    }
    if (-not $ready) { throw 'Inference router did not become healthy within 120 seconds.' }

    $payload = '{"model":"fixture","messages":[{"role":"user","content":"Reply with READY."}],"max_tokens":512,"temperature":0}'
    $body = $payload | docker exec -i $container curl --fail-with-body --silent --show-error `
        --max-time 600 --header 'Content-Type: application/json' `
        --data-binary '@-' http://127.0.0.1:10732/v1/chat/completions
    if ($LASTEXITCODE -ne 0) { throw 'Routed completion request failed.' }
    $response = ($body -join "`n") | ConvertFrom-Json
    $content = $response.choices[0].message.content
    if ([string]::IsNullOrWhiteSpace($content)) { throw 'Completion has no assistant text.' }

    [pscustomobject]@{
        Status = 'passed'
        Image = $ImageRef
        Model = $model
        ModelSha256 = $sha
        AssistantText = $content
    }
}
catch {
    if ($started) { docker logs --tail 100 $container 2>&1 | Out-Host }
    throw
}
finally {
    if ($started) { docker rm --force $container *> $null }
}
