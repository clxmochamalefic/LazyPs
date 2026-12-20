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
    param()

    begin {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function begin"
    }

    process {
        Set-PSReadLineKeyHandler -Chord Tab `
            -BriefDescription "LazyPS" `
            -Description "Load modules before command completion" `
            -ScriptBlock {
                param($key, $arg)
                Invoke-LazyLoadHook -Key $key -Arg $arg
            }
    }
    
    end {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function ended"
    }
}
