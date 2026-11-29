# Boot the image through /init and check services and MCP without a model.
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string] $ImageRef
)

$ErrorActionPreference = 'Stop'
$container = "indigo-runtime-smoke-$PID"
$started = $false

function Invoke-McpRequest {
    param([int] $Port, [string] $Payload, [int] $RequestId, [string] $ResultField)

    $body = $Payload | docker exec -i $container curl --fail-with-body --silent --show-error `
        --max-time 30 --header 'Content-Type: application/json' `
        --header 'Accept: application/json, text/event-stream' `
        --data-binary '@-' "http://127.0.0.1:$Port/mcp"
    if ($LASTEXITCODE -ne 0) { throw "MCP request failed on port $Port" }

    $raw = ($body -join "`n").Trim()
    $events = [regex]::Matches($raw, '(?m)^data:[ \t]*(.+)\r?$')
    $json = if ($events.Count) { $events[$events.Count - 1].Groups[1].Value } else { $raw }
    $response = $json | ConvertFrom-Json
    if ($response.jsonrpc -ne '2.0' -or $response.id -ne $RequestId -or $response.error) {
        throw "Unexpected MCP response on port $Port`: $json"
    }
    $result = $response.result
    if ($null -eq $result -or $null -eq $result.PSObject.Properties[$ResultField]) {
        throw "MCP response on port $Port has no $ResultField`: $json"
    }
    if ($ResultField -eq 'tools' -and ($null -eq $result.tools -or @($result.tools).Count -eq 0)) {
        throw "MCP server on port $Port returned no tools"
    }
}

try {
    $null = docker run --detach --name $container --hostname $container `
        --restart no --shm-size 1gb `
        --env INDIGO_ENABLE_INFERENCE=1 `
        --env INDIGO_ENABLE_FILESYSTEM=1 `
        --env INDIGO_ENABLE_RUST_ANALYZER=1 `
        --env INDIGO_ENABLE_CODEGRAPH=1 `
        --env INDIGO_ENABLE_GORTEX=1 `
        --env INDIGO_ENABLE_OPENVIKING=0 `
        --env INDIGO_ENABLE_PINOKIO=0 `
        $ImageRef sleep infinity
    if ($LASTEXITCODE -ne 0) { throw "Could not start $ImageRef" }
    $started = $true

    $deadline = (Get-Date).AddSeconds(240)
    $healthy = $false
    while ((Get-Date) -lt $deadline) {
        $running = docker inspect --format '{{.State.Running}}' $container
        if ($LASTEXITCODE -ne 0 -or $running -ne 'true') {
            throw 'Runtime smoke container exited before becoming healthy'
        }
        docker exec $container /healthcheck *> $null
        if ($LASTEXITCODE -eq 0) { $healthy = $true; break }
        Start-Sleep -Seconds 5
    }
    if (-not $healthy) { throw 'Runtime smoke services did not become healthy within 240 seconds' }

    $null = docker exec $container /bin/bash -c '
        test -r /home/nonroot/.config/llama-swap/config.yaml &&
        test -r /home/nonroot/.config/opencode/opencode.json &&
        command -v llama-swap && command -v llama-server &&
        command -v codegraph && command -v gortex
    '
    if ($LASTEXITCODE -ne 0) { throw 'Runtime configuration or binaries are missing' }

    $initialize = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"indigo-runtime-smoke","version":"1"}}}'
    $listTools = '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'
    foreach ($endpoint in @(
        @{ Name = 'filesystem'; Port = 11002 },
        @{ Name = 'rust-analyzer'; Port = 11003 },
        @{ Name = 'codegraph'; Port = 11004 },
        @{ Name = 'gortex'; Port = 11005 }
    )) {
        Write-Output "checking $($endpoint.Name) MCP initialization and tools/list"
        Invoke-McpRequest $endpoint.Port $initialize 1 'serverInfo'
        Invoke-McpRequest $endpoint.Port $listTools 2 'tools'
    }

    $null = docker stop --time 15 $container
    if ($LASTEXITCODE -ne 0) { throw 'Container failed to stop cleanly' }
    Write-Output "runtime startup, MCP protocol, and shutdown passed for $ImageRef"
}
catch {
    if ($started) {
        docker logs --tail 120 $container 2>&1 | Out-Host
        docker exec $container tail -n 40 /etc/services.d/code-server/log 2>&1 | Out-Host
    }
    throw
}
finally {
    if ($started) { docker rm --force $container *> $null }
}
