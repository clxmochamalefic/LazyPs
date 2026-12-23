function Add-LazyLoad {
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName='Module')]
    param(
        [Parameter(Mandatory, Position=0)]
        [Alias('Base','Key')]
        [string[]]$BaseCommand,

        [Parameter(Mandatory, ParameterSetName='Module')]
        [string]$Module,

        [Parameter(Mandatory, Position=1, ParameterSetName='Script')]
        [Alias('LazyCall','Value')]
        [string]$LazyCallCommand,

        [ValidateSet('Completion','Execute','Both')][string]$Trigger = 'Completion',
        [AllowEmptyString()][string]$Group = '',
        [switch]$Force
    )
    foreach ($command in $BaseCommand) {
        if (-not (Test-LazyRegistrationName $command)) { throw 'Invalid command name.' }
    }
    if ($Group -and -not (Test-LazyRegistrationName $Group)) { throw 'Invalid group name.' }
    if ($PSCmdlet.ParameterSetName -eq 'Module') {
        if (-not (Test-LazyRegistrationName $Module)) { throw 'Specify a module name, not a path.' }
        $entry = @{ Version=2; Trigger=$Trigger; Group=$Group; Type='Module'; Value=$Module }
    } else {
        if ([string]::IsNullOrWhiteSpace($LazyCallCommand)) { throw 'Script action cannot be empty.' }
        $entry = @{ Version=2; Trigger=$Trigger; Group=$Group; Type='Script'; Value=$LazyCallCommand }
    }

    foreach ($command in $BaseCommand) {
        $entry.Command = $command
        $path = Join-Path (Get-PreferencePath) "$command.json"
        if (Test-Path -LiteralPath $path) {
            if ((Get-Item -LiteralPath $path).Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw 'Linked registration files are not supported.'
            }
            if (-not $Force -and -not $WhatIfPreference -and
                -not $PSCmdlet.ShouldContinue("Replace $command?", 'Existing registration')) { continue }
        }
        if ($PSCmdlet.ShouldProcess($path, 'Save lazy-load registration')) {
            Init
            $entry | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $path -Encoding utf8 -ErrorAction Stop
            [void]$script:ApprovedLazyActions.Remove((Get-LazyActionKey $entry))
            if (Get-Command Reset-LazyRegistrationIndex -ErrorAction SilentlyContinue) { Reset-LazyRegistrationIndex }
            Write-Host "Registered $command ($Trigger). The first matching trigger will request approval."
        }
    }
}
Set-Alias addlazy Add-LazyLoad
