. "${PSScriptRoot}\..\Private\Init.ps1"
. "${PSScriptRoot}\..\Private\Get-PreferencePath.ps1"

$script:LazyLoaded = [System.Collections.Generic.HashSet[string]]::new(
    [StringComparer]::OrdinalIgnoreCase
)

function Invoke-LazyLoadHook {
    <#
        .Synopsis
            Add lazy-load preference

        .Description

        .Inputs

        .Link
            Enable-LazyLoad
    #>

    [CmdletBinding( SupportsShouldProcess )]
    [OutputType( [Void] )]
    param($Key, $Arg)

    begin {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function begin"
        Init
    }

    process {

    $line = ''
    $cursorPos = 0
    $needsRedraw = $false

    try {
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
            [ref]$line,
            [ref]$cursorPos
        )

        $command = ($line.TrimStart() -split '\s+', 2)[0]

        if ([string]::IsNullOrEmpty($command)) {
            return
        }

        # 単純なコマンド名のみ許可
        if ($command -notmatch '^[a-zA-Z0-9_.-]+$') {
            return
        }

        if ($script:lazyLoaded.Contains($command)) {
            return
        }

        $preferencePath = Get-PreferencePath
        $path = Join-Path $preferencePath "${command}.ps1"

        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            return
        }

        # コンソールの描画位置を調整
        [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($line.Length)
        [Console]::Write("`e[0K")
        Write-Host ""

        $needsRedraw = $true

        Write-Host "Lazy loading: $command" -ForegroundColor Green

        # 登録されたスクリプトを実行
        $ErrorActionPreference = 'Stop'
        & $path

        [void]$script:lazyLoaded.Add($command)

    } catch {
        Write-Host "Lazy loading failed: $_" -ForegroundColor Red

    } finally {
        if ($needsRedraw) {
            [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt(
                $null,
                [Console]::CursorTop
            )

            [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursorPos)
        }

        [Microsoft.PowerShell.PSConsoleReadLine]::Complete($Key, $Arg)
    }
    }

    end {
        Write-Verbose "$($MyInvocation.MyCommand.Name):: Function ended"
    }
}

