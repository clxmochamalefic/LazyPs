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
        Set-PSReadLineKeyHandler -Chord Tab -BriefDescription "LazyPS" `
            -Description "Load registrations before command completion" -ScriptBlock {
                param($key, $arg)
                Invoke-LazyLoadHook -Key $key -Arg $arg -Trigger Completion
            }
        Set-PSReadLineKeyHandler -Chord Enter -BriefDescription "LazyPSExecute" `
            -Description "Load registrations before accepting command line" -ScriptBlock {
                param($key, $arg)
                Invoke-LazyLoadHook -Key $key -Arg $arg -Trigger Execute
            }
    }
    
    end {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function ended"
    }
}
