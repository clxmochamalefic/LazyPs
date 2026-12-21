$script:LazyLoaded = [System.Collections.Generic.HashSet[string]]::new(
    [StringComparer]::OrdinalIgnoreCase
)

function Invoke-LazyLoadHook {
    [CmdletBinding()]
    param($Key, $Arg)

    $line = ''
    $cursorPos = 0
    $needsRedraw = $false

    try {
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
            [ref]$line, [ref]$cursorPos
        )
        $command = ($line.TrimStart() -split '\s+', 2)[0]
        if (-not (Test-LazyRegistrationName $command) -or $script:LazyLoaded.Contains($command)) { return }

        # Fail closed before reading or executing any registration in elevated sessions.
        if (Test-LazyElevatedSession) { return }
        $entry = Read-LazyRegistration $command
        if ($null -eq $entry) { return }

        # Move to the end of the editing buffer before any terminal output.
        [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($line.Length)
        [Console]::Write("`e[0K")
        Write-Host ""
        $needsRedraw = $true

        # Approval and execution use the same validated in-memory entry.
        # The file is never read again after the approval prompt.
        if (-not (Request-LazyLoadApproval $entry)) { return }

        Write-Host "Lazy loading: $command" -ForegroundColor Green
        $ErrorActionPreference = 'Stop'
        if ($entry.Type -eq 'Module') {
            Import-Module -Name $entry.Value -Global -ErrorAction Stop
        } else {
            & ([scriptblock]::Create($entry.Value))
        }
        [void]$script:LazyLoaded.Add($command)
    } catch {
        if (-not $needsRedraw) {
            [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($line.Length)
            [Console]::Write("`e[0K")
            Write-Host ""
            $needsRedraw = $true
        }
        Write-Host "Lazy loading failed: $_" -ForegroundColor Red
    } finally {
        try {
            if ($needsRedraw) {
                [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt($null, [Console]::CursorTop)
                [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursorPos)
            }
        } finally {
            [Microsoft.PowerShell.PSConsoleReadLine]::Complete($Key, $Arg)
        }
    }
}
