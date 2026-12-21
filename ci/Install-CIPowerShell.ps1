$ErrorActionPreference = 'Stop'
$version = '7.7.1'
$asset = "PowerShell-$version-win-x64.zip"
$expected = '8F4C3878C8DA9A5A599C23294FD585AB3C4269A4EC140CF18B7904CDCA132A48'
$archive = Join-Path $env:RUNNER_TEMP $asset
$destination = Join-Path $env:RUNNER_TEMP 'lazyps-pwsh'
Invoke-WebRequest -Uri "https://github.com/PowerShell/PowerShell/releases/download/v$version/$asset" -OutFile $archive
if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $expected) {
    throw 'Unexpected PowerShell archive checksum.'
}
Expand-Archive -LiteralPath $archive -DestinationPath $destination -Force
