. "${PSScriptRoot}\..\Private\Init.ps1"
. "${PSScriptRoot}\..\Private\Get-PreferencePath.ps1"

. "${PSScriptRoot}\EnumLazyLoadType.ps1"

function Get-LazyLoad {
    <#
    .Synopsis
        Get lazy-load preference

    .Description

    .Inputs

    .Link
        Add-LazyLoad
        Invoke-LazyLoadHook
    #>

    [CmdletBinding( SupportsShouldProcess )]
    [OutputType( [Void] )]
    param(
        [Parameter( Position = 0 )]
        [Alias( "Base", "Key" )]
        [String]
        $BaseCommand
    )

    begin {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function begin"

        Init
    }

    process {
        $preferencePath = Get-PreferencePath
        $baseCommandLength = 0

        $preferenceList = [System.Collections.Generic.List[string]]::new()
        $hasGiveCommand = [string]::IsNullOrEmpty($BaseCommand)
        Write-Verbose "BaseCommand: ${hasGiveCommand}"
        Write-Verbose " hasCommand: ${hasGiveCommand}"
        if (-not $hasGiveCommand) {
            Get-ChildItem -Path $preferencePath -Filter "*.ps1" | ForEach-Object {
                $preferenceList.Add($_.BaseName)
                Write-Verbose $_.BaseName
            }
        } else {
            $preferenceList.Add($BaseCommand)
        }

        $baseCommandLength = ($preferenceList | Measure-Object -Maximum -Property Length).Maximum

        foreach ($preference in $preferenceList) {
            $path = Join-Path $preferencePath "${preference}.ps1"
            if (-not (Test-Path $path)) {
                # 存在しない場合はスキップ
                continue
            }

            $padding = " " * ($baseCommandLength - $preference.Length)
            $content = Get-Content -Path $path -ErrorAction SilentlyContinue
            Write-Host "${padding}${preference} : ${content}" -ForegroundColor Green
        }
    }

    end {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function ended"
    }
}

Set-Alias getlazy Add-LazyLoad


