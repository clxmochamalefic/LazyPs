function Approve-LazyLoad {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param([Parameter(Mandatory,Position=0)][string]$BaseCommand)
    if (Test-LazyElevatedSession) { throw 'Custom actions cannot be approved in an elevated or unsupported session.' }
    $entry = Read-LazyRegistration $BaseCommand
    if ($null -eq $entry -or $entry.Type -ne 'Script') { throw 'No custom action registered.' }
    # Approval applies to the exact text read, not to a mutable file path.
    $display = ConvertTo-Json -InputObject $entry.Value -Compress -EscapeHandling EscapeNonAscii
    if ($PSCmdlet.ShouldProcess($BaseCommand, "Approve custom action for this session: $display")) {
        $script:ApprovedLazyScripts[$BaseCommand] = $entry.Value
    }
}
