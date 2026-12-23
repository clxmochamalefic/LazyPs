function Enable-LazyLoad {
    <#
    .SYNOPSIS
        Enable LazyPS completion and/or execution hooks.
    .DESCRIPTION
        Without -Trigger, enables only Tab completion and prints usage.
        Enter interception is explicitly opt-in. Calls are cumulative.
        Existing custom bindings are not overwritten.
    .EXAMPLE
        Enable-LazyLoad
    .EXAMPLE
        Enable-LazyLoad -Trigger Execute
    .EXAMPLE
        Enable-LazyLoad -Trigger Both
    .LINK
        Disable-LazyLoad
    #>
    [CmdletBinding()]
    param(
        [ValidateRange(0,60000)][int]$IndexRefreshMilliseconds = 2000,
        [ValidateSet('Completion','Execute','Both')][string]$Trigger = 'Completion'
    )

    Enable-LazyHookBinding @(Get-LazyHookTriggers $Trigger)
    $script:LazyIndexRefreshMilliseconds = $IndexRefreshMilliseconds
    Reset-LazyRegistrationIndex

    if (-not $PSBoundParameters.ContainsKey('Trigger')) {
        Write-Host 'LazyPS usage: Enable-LazyLoad -Trigger <Completion|Execute|Both>'
        Write-Host '  Completion (Tab) is enabled by default; Execute (Enter) requires explicit opt-in.'
        Write-Host '  Disable-LazyLoad -Trigger <Completion|Execute|Both> restores previous bindings.'
    }
}
