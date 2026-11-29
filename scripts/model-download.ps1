# Download the small GGUF fixture used for local inference acceptance.
param(
    [string] $Repository = 'Qwen/Qwen2.5-0.5B-Instruct-GGUF',
    [string] $Quantization = 'Q4_K_M',
    [string] $ModelDirectory
)

$ErrorActionPreference = 'Stop'
if (-not $ModelDirectory) {
    $ModelDirectory = Join-Path (Split-Path $PSScriptRoot -Parent) '.indigo/models'
}
Write-Output 'Model download: ACORN, then direct Hugging Face fallback if needed.'
$directory = (New-Item -ItemType Directory -Force -Path $ModelDirectory).FullName
$defaultRepository = 'Qwen/Qwen2.5-0.5B-Instruct-GGUF'
$defaultQuantization = 'Q4_K_M'
$defaultFile = 'qwen2.5-0.5b-instruct-q4_k_m.gguf'

if (Get-Command acorn -ErrorAction SilentlyContinue) {
    $acornSucceeded = $false
    try {
        acorn download model $Repository --quantization $Quantization --output $directory
        $acornSucceeded = $LASTEXITCODE -eq 0
    } catch {
        Write-Warning "ACORN failed: $_"
    }
    if (-not $acornSucceeded) {
        Write-Warning 'ACORN could not resolve the model. Trying the official GGUF file directly.'
    }
} else {
    Write-Warning 'ACORN is unavailable. Trying the official GGUF file directly.'
}

$models = @(Get-ChildItem -LiteralPath $directory -Recurse -Filter '*.gguf' -File)
if ($models.Count -eq 0 -and $Repository -eq $defaultRepository -and $Quantization -eq $defaultQuantization) {
    $destination = Join-Path $directory $defaultFile
    $partial = "$destination.partial"
    $url = "https://huggingface.co/$defaultRepository/resolve/main/${defaultFile}?download=true"
    try {
        Invoke-WebRequest -Uri $url -OutFile $partial
        $file = Get-Item -LiteralPath $partial
        if ($file.Length -lt 100MB) { throw "Downloaded file is unexpectedly small ($($file.Length) bytes)." }
        $stream = [System.IO.File]::OpenRead($partial)
        try {
            $magic = New-Object byte[] 4
            if ($stream.Read($magic, 0, 4) -ne 4 -or
                [System.Text.Encoding]::ASCII.GetString($magic) -ne 'GGUF') {
                throw 'Downloaded file is not a GGUF model.'
            }
        } finally { $stream.Dispose() }
        Move-Item -LiteralPath $partial -Destination $destination -Force
    } catch {
        throw "Both ACORN resolution and the direct Hugging Face download failed: $_"
    } finally {
        Remove-Item -LiteralPath $partial -ErrorAction SilentlyContinue
    }
}

$models = @(Get-ChildItem -LiteralPath $directory -Recurse -Filter '*.gguf' -File)
if ($models.Count -eq 0) { throw "No GGUF file found under $directory. The direct fallback supports only $defaultRepository at $defaultQuantization." }
$models | Select-Object FullName, Length
