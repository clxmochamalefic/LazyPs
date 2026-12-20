function Get-PreferencePath {
    [OutputType( [string] )]
    param()
    begin {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function begin"
    }

    process {
        $preferencePath = Join-Path $env:LOCALAPPDATA "lazyps"
        return $preferencePath
    }

    end {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function ended"
    }
}

