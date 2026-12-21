function Approve-LazyLoad {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param([Parameter(Mandatory,Position=0)][string]$BaseCommand)
    if (Test-LazyElevatedSession) { throw 'Actions cannot be approved in an elevated or unsupported session.' }
    $entry = Read-LazyRegistration $BaseCommand
    if ($null -eq $entry) { throw 'No action registered.' }
    $display = Format-LazyAction $entry
    if ($PSCmdlet.ShouldProcess($BaseCommand, "Approve action for this session: $display")) {
        Set-LazyActionApproval $entry
    }
}
