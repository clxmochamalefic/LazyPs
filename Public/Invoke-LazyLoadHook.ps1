# Co-developed by cocoalix and Sauvagesse Etoile (ChatGPT).

$script:LazyLoaded = [System.Collections.Generic.Dictionary[string,object]]::new(
    [StringComparer]::OrdinalIgnoreCase
)

function Get-LazyInteractiveCommands {
    param($Ast, [string]$Trigger, [int]$Cursor)
    # Only direct top-level pipeline commands; never traverse script blocks or
    # nested expressions that might not execute. For completion, use the
    # command containing the cursor (including trailing whitespace).
    $commands = @($Ast.EndBlock.Statements | ForEach-Object {
        if ($_ -is [System.Management.Automation.Language.PipelineAst]) { $_.PipelineElements }
    } | Where-Object { $_ -is [System.Management.Automation.Language.CommandAst] })
    if ($Trigger -eq 'Completion') {
        $commands = @($commands | Where-Object { $_.Extent.StartOffset -le $Cursor } | Select-Object -Last 1)
    }
    foreach ($command in $commands) {
        $name = $command.GetCommandName()
        if (Test-LazyRegistrationName $name) { $name }
    }
}

function Invoke-LazyLoadHook {
    [CmdletBinding()]
    param($Key, $Arg, [ValidateSet('Completion','Execute')][string]$Trigger='Completion',
        [ValidateSet('AcceptLine','ValidateAndAcceptLine')][string]$AcceptFunction='AcceptLine')

    $line = ''
    $cursorPos = 0
    $ast = $null
    $tokens = $null
    $errors = $null
    $needsRedraw = $false
    $allowExecution = $true

    try {
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursorPos)
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$ast, [ref]$tokens, [ref]$errors, [ref]$cursorPos)
        # Preserve PSReadLine's multiline and syntax-error handling.
        if ($Trigger -eq 'Execute' -and $errors.Count -gt 0) { return }
        $commands = @(Get-LazyInteractiveCommands $ast $Trigger $cursorPos)
        foreach ($command in $commands) {
            if (-not (Test-LazyRegistrationCandidate $command)) { continue }
            # Fail closed before reading or executing registrations in elevated sessions.
            if (Test-LazyElevatedSession) { continue }
            $entry = Read-LazyRegistration $command
            if ($null -eq $entry -or $entry.Trigger -notin @($Trigger,'Both')) { continue }
            if (Test-LazyActionSnapshot $script:LazyLoaded $entry) { continue }

            if (-not $needsRedraw) {
                [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($line.Length)
                [Console]::Write("`e[0K")
                Write-Host ""
                $needsRedraw = $true
            }
            # Approval and execution use the same validated snapshot.
            if (-not (Request-LazyLoadApproval $entry)) {
                $allowExecution = $false
                return
            }

            Write-Host "Lazy loading: $command" -ForegroundColor Green
            $ErrorActionPreference = 'Stop'
            if ($entry.Type -eq 'Module') {
                Import-Module -Name $entry.Value -Global -ErrorAction Stop
            } else {
                # Explicit global functions and environment changes survive this scope.
                $action = [scriptblock]::Create($entry.Value)
                & $action | Out-Host
            }
            Set-LazyActionSnapshot $script:LazyLoaded $entry
        }
    } catch {
        $allowExecution = $false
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
            if ($Trigger -eq 'Completion') {
                [Microsoft.PowerShell.PSConsoleReadLine]::Complete($Key, $Arg)
            } elseif ($allowExecution) {
                if ($AcceptFunction -eq 'ValidateAndAcceptLine') {
                    [Microsoft.PowerShell.PSConsoleReadLine]::ValidateAndAcceptLine($Key, $Arg)
                } else {
                    [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine($Key, $Arg)
                }
            }
        }
    }
}
