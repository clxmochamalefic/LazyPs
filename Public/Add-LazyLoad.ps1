function Add-LazyLoad {
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName='Module')]
    param(
        [Parameter(Mandatory, Position=0)]
        [Alias('Base','Key')]
        [string]$BaseCommand,

        [Parameter(Mandatory, ParameterSetName='Module')]
        [string]$Module,

        [Parameter(Mandatory, Position=1, ParameterSetName='Script')]
        [Alias('LazyCall','Value')]
        [string]$LazyCallCommand,

        [switch]$Force
    )
    if (-not (Test-LazyRegistrationName $BaseCommand)) { throw 'Invalid command name.' }
    if ($PSCmdlet.ParameterSetName -eq 'Module') {
        if (-not (Test-LazyRegistrationName $Module)) { throw 'Specify a module name, not a path.' }
        $entry = @{ Version=1; Command=$BaseCommand; Type='Module'; Value=$Module }
    } else {
        if ([string]::IsNullOrWhiteSpace($LazyCallCommand)) { throw 'Script action cannot be empty.' }
        $entry = @{ Version=1; Command=$BaseCommand; Type='Script'; Value=$LazyCallCommand }
    }

    $path = Join-Path (Get-PreferencePath) "$BaseCommand.json"
    if (Test-Path -LiteralPath $path) {
        if ((Get-Item -LiteralPath $path).Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw 'Linked registration files are not supported.'
        }
        if (-not $Force -and -not $WhatIfPreference -and
            -not $PSCmdlet.ShouldContinue("Replace $BaseCommand?", 'Existing registration')) { return }
    }
    if ($PSCmdlet.ShouldProcess($path, 'Save lazy-load registration')) {
        Init
        $entry | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $path -Encoding utf8 -ErrorAction Stop
        [void]$script:ApprovedLazyScripts.Remove($BaseCommand)
        if (Get-Command Reset-LazyRegistrationIndex -ErrorAction SilentlyContinue) { Reset-LazyRegistrationIndex }
        if ($entry.Type -eq 'Script') {
            Write-Host "Custom action registered but disabled until Approve-LazyLoad $BaseCommand."
        }
    }
}
Set-Alias addlazy Add-LazyLoad
