$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($env:PSGALLERY_API_KEY)) {
    throw 'PSGALLERY_API_KEY is not configured.'
}
try {
    Publish-PSResource -Path (Join-Path $env:RUNNER_TEMP 'lazyps-release/lazyps') -Repository PSGallery -ApiKey $env:PSGALLERY_API_KEY -ErrorAction Stop
} finally {
    Remove-Item Env:PSGALLERY_API_KEY -ErrorAction SilentlyContinue
}
