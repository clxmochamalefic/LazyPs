. "${PSScriptRoot}\Get-PreferencePath.ps1"

function Init {
    param()
    begin {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function begin"
    }

    process {
        $preferencePath = Get-PreferencePath
        if (-not (Test-Path $preferencePath)) {
            New-Item -Path $preferencePath -ItemType Directory -Force | Out-Null
            Write-Verbose "$($MyInvocation.MyCommand.Name):: Creating preference path: $preferencePath"
        }
    }

    end {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function ended"
    }
}
