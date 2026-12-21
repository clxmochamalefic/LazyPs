. "${PSScriptRoot}\Invoke-LazyLoadHook.ps1"


function Enable-LazyLoad {
    <#
    .Synopsis
        Enable lazy-load preference

    .Description

    .Inputs

    .Link
        Invoke-LazyLoadHook
    #>
    [CmdletBinding()]
    param([ValidateRange(0,60000)][int]$IndexRefreshMilliseconds = 2000)

    begin {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function begin"
    }

    process {
        $script:LazyIndexRefreshMilliseconds = $IndexRefreshMilliseconds
        Reset-LazyRegistrationIndex
        Set-PSReadLineKeyHandler -Chord Tab `
            -BriefDescription "LazyPS" `
            -Description "Load modules before command completion" `
            -ScriptBlock {
                param($key, $arg)
                $line = ''
                $cursor = 0
                [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
                $command = ($line.TrimStart() -split '\s+', 2)[0]
                if (Test-LazyRegistrationCandidate $command) {
                    Invoke-LazyLoadHook -Key $key -Arg $arg
                } else {
                    [Microsoft.PowerShell.PSConsoleReadLine]::Complete($key, $arg)
                }
            }
    }
    
    end {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function ended"
    }
}
