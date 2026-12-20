. "${PSScriptRoot}\..\Private\Init.ps1"
. "${PSScriptRoot}\..\Private\Get-PreferencePath.ps1"

. "${PSScriptRoot}\EnumLazyLoadType.ps1"

function Add-LazyLoad {
    <#
    .Synopsis
        Add lazy-load preference

    .Description

    .Inputs

    .Link
        Get-LazyLoad
        Invoke-LazyLoadHook
    #>

    [CmdletBinding( SupportsShouldProcess )]
    [OutputType( [Void] )]
    param(
        [Parameter( Mandatory, Position = 0 )]
        [Alias( "Base", "Key" )]
        [String]
        $BaseCommand

        ,
        [Parameter( Mandatory, Position = 1 )]
        [Alias( "LazyCall",  "Value" )]
        [String]
        $LazyCallCommand

        #,
        #[Parameter( ValueFromPipeline )]
        #[Alias( "Dictionary" )]
        #[Dictionary]
        #$Dictionary,
    )

    begin {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function begin"

        Init
    }

    process {
        $preferencePath = Get-PreferencePath

        $filePath = Join-Path $preferencePath "${BaseCommand}.ps1"
    
        if (Test-Path $filePath) {
            Write-Verbose "$($MyInvocation.MyCommand.Name):: File already exists: $filePath"

            Write-Host "that is already exists: ${BaseCommand}" -ForegroundColor Yellow
            Write-Host "do you want to overwrite it? (y/N)" -ForegroundColor Yellow

            $key = Read-Host 

            if ($key -ne 'y' -and $key -ne 'Y') {
                Write-Host "... Aborted." -ForegroundColor Yellow
                return
            }

        }

        Set-Content -Path $filePath -Value $LazyCallCommand -Force

        $verb = "saved: BaseCommand: ${BaseCommand} / LazyCallCommand: ${LazyCallCommand}"
        Write-Verbose "$($MyInvocation.MyCommand.Name):: ${verb}"
    }

    end {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function ended"
    }
}

Set-Alias addlazy Add-LazyLoad

