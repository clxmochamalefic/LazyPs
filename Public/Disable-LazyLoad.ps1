function Disable-LazyLoad {
    <#
    .SYNOPSIS
        Disable LazyPS hooks and restore previous built-in key bindings.
    .DESCRIPTION
        Defaults to Completion (Tab). Does not unload modules or undo actions.
        If another component replaced a binding, it is left untouched.
    .EXAMPLE
        Disable-LazyLoad -Trigger Execute
    .EXAMPLE
        Disable-LazyLoad -Trigger Both
    #>
    [CmdletBinding()]
    param([ValidateSet('Completion','Execute','Both')][string]$Trigger = 'Completion')

    Disable-LazyHookBinding @(Get-LazyHookTriggers $Trigger)
}
