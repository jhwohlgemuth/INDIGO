# Check the built image contents from a Windows PowerShell session.
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string] $ImageRef
)

$ErrorActionPreference = 'Stop'

docker run --rm --entrypoint /bin/bash $ImageRef -c '
    test -x /healthcheck &&
    test -x /home/linuxbrew/.linuxbrew/bin/llama-swap &&
    command -v llama-server &&
    command -v codegraph &&
    command -v gortex &&
    codegraph version &&
    gortex version &&
    test -r /etc/indigo/defaults/llama-swap.yaml &&
    test -r /usr/share/doc/indigo/THIRD_PARTY_NOTICES.md
'
if ($LASTEXITCODE -ne 0) { throw "Image smoke failed for $ImageRef" }
Write-Output "image contents passed for $ImageRef"
