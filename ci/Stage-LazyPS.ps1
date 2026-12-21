$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $root 'lazyps.psd1'
$manifest = Import-PowerShellDataFile -LiteralPath $manifestPath
if ($env:REQUESTED_VERSION -notmatch '^[0-9]+\.[0-9]+\.[0-9]+$' -or
    $manifest.ModuleVersion -ne $env:REQUESTED_VERSION -or
    $manifest.PrivateData.PSData.Prerelease) {
    throw 'The requested stable version must exactly match the module manifest.'
}
$destination = Join-Path $env:RUNNER_TEMP 'lazyps-release/lazyps'
if (Test-Path -LiteralPath $destination) { throw 'Staging directory already exists.' }
New-Item -ItemType Directory -Path $destination | Out-Null
foreach ($name in @('lazyps.psd1','lazyps.psm1','Public','Private','LICENSE','README.md')) {
    Copy-Item -LiteralPath (Join-Path $root $name) -Destination $destination -Recurse -ErrorAction Stop
}
Test-ModuleManifest -Path (Join-Path $destination 'lazyps.psd1') -ErrorAction Stop | Out-Null
