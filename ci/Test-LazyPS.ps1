$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$module = Join-Path $root 'lazyps.psd1'
foreach ($file in Get-ChildItem -LiteralPath $root -File -Recurse | Where-Object {
    $_.Extension -in '.ps1', '.psm1', '.psd1' -and $_.FullName -notmatch '[\\/]\.git[\\/]'
}) {
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
    if ($errors.Count -gt 0) {
        throw "Parse errors in $($file.FullName): $($errors -join '; ')"
    }
}
Test-ModuleManifest -Path $module -ErrorAction Stop | Out-Null
Install-PSResource -Name Pester -Version '5.7.1' -Repository PSGallery -Scope CurrentUser -TrustRepository -ErrorAction Stop
Import-Module Pester -RequiredVersion '5.7.1' -Force -ErrorAction Stop
$result = Invoke-Pester -Path (Join-Path $root 'Tests') -PassThru -Output Detailed
if ($result.Result -ne 'Passed' -or $result.PassedCount -lt 1 -or $result.FailedCount -gt 0) {
    throw "Pester did not pass: $($result.Result), $($result.PassedCount) passed, $($result.FailedCount) failed."
}
