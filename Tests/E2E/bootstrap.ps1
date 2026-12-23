$ErrorActionPreference = 'Stop'
Import-Module PSReadLine -ErrorAction Stop
Import-Module (Join-Path $env:LAZYPS_ROOT 'lazyps.psd1') -Force -ErrorAction Stop
Set-PSReadLineOption -EditMode Emacs -PredictionSource None -BellStyle None
function global:prompt { 'LPS> ' }

$module = Get-Module lazyps
# Hosted Windows runners can be elevated. Override only the privilege
# predicate in this isolated test process, never in production source.
& $module {
    if ($env:LAZYPS_TEST_ELEVATION -eq 'elevated') {
        function script:Test-LazyElevatedSession { $true }
    } elseif (Test-LazyElevatedSession) {
        function script:Test-LazyElevatedSession { $false }
    }
}

foreach ($name in @('lazypsaccept','lazypsdecline','lazypsfail','lazypsmodule','lazypsplain','lazypscursor','lazypsstale','lazypsrun','lazypsother','lazypsrunfail','lazypsboth')) {
    Set-Item -Path "Function:global:$name" -Value {
        param([string]$Item)
        Write-Host "E2E_RESULT:$Item"
    }
    Register-ArgumentCompleter -CommandName $name -ParameterName Item -ScriptBlock {
        param($commandName,$parameterName,$wordToComplete,$commandAst,$fakeBoundParameters)
        [System.Management.Automation.CompletionResult]::new('vanilla','vanilla','ParameterValue','fallback')
    }
}

$accepted = @'
[IO.File]::AppendAllText($env:LAZYPS_TEST_LOG, "accepted;")
Register-ArgumentCompleter -CommandName lazypsaccept -ParameterName Item -ScriptBlock {
    [System.Management.Automation.CompletionResult]::new('verified','verified','ParameterValue','loaded')
}
'@
Add-LazyLoad lazypsaccept -LazyCallCommand $accepted
Add-LazyLoad lazypsdecline -LazyCallCommand '[IO.File]::AppendAllText($env:LAZYPS_TEST_LOG,"declined")'
Add-LazyLoad lazypsfail -LazyCallCommand 'throw "E2E_EXPECTED_FAILURE"'
Add-LazyLoad lazypscursor -LazyCallCommand '[IO.File]::AppendAllText($env:LAZYPS_TEST_LOG,"cursor")'
Add-LazyLoad lazypsstale -LazyCallCommand '[IO.File]::AppendAllText($env:LAZYPS_TEST_LOG,"original")'

$fixtureRoot = Join-Path $env:LOCALAPPDATA 'fixture-modules'
$fixture = Join-Path $fixtureRoot 'LazyPSE2EFixture'
New-Item -Path $fixture -ItemType Directory -Force | Out-Null
@'
[IO.File]::AppendAllText($env:LAZYPS_TEST_LOG,"module")
Register-ArgumentCompleter -CommandName lazypsmodule -ParameterName Item -ScriptBlock {
    [System.Management.Automation.CompletionResult]::new('verified','verified','ParameterValue','loaded module')
}
'@ | Set-Content -LiteralPath (Join-Path $fixture 'LazyPSE2EFixture.psm1')
$env:PSModulePath = "$fixtureRoot$([IO.Path]::PathSeparator)$env:PSModulePath"
Add-LazyLoad lazypsmodule -Module LazyPSE2EFixture

Set-PSReadLineKeyHandler -Chord F12 -ScriptBlock {
    $line=''
    $cursor=0
    [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line,[ref]$cursor)
    [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($line.Length)
    [Console]::Write("`e[0K")
    Write-Host ""
    Write-Host "E2E_BUFFER:$cursor|$line"
    [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt($null,[Console]::CursorTop)
    [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursor)
}
Add-LazyLoad -BaseCommand @('lazypsrun','lazypsother') -Trigger Execute -Group runtime -LazyCallCommand '$env:LAZYPS_TEST_ACTIVATED = "yes"; [IO.File]::AppendAllText($env:LAZYPS_TEST_LOG,"activated;")'
Add-LazyLoad lazypsrunfail -Trigger Execute -LazyCallCommand 'throw "E2E_EXEC_FAILURE"'
Add-LazyLoad lazypsboth -Trigger Both -LazyCallCommand '[IO.File]::AppendAllText($env:LAZYPS_TEST_LOG,"both;")'
function global:lazypsrun {
    param([string]$Item)
    Write-Host "E2E_RESULT:$Item/$env:LAZYPS_TEST_ACTIVATED"
}
function global:lazypsother {
    param([string]$Item)
    Write-Host "E2E_RESULT:$Item/$env:LAZYPS_TEST_ACTIVATED"
}
if ($env:LAZYPS_TEST_HOOKS -eq 'default') {
    Enable-LazyLoad
} elseif ($env:LAZYPS_TEST_HOOKS -eq 'custom') {
    Set-PSReadLineKeyHandler -Chord Enter -BriefDescription E2ECustomEnter -ScriptBlock {
        param($key,$arg)
        [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine($key,$arg)
    }
    Enable-LazyLoad
} else {
    Enable-LazyLoad -Trigger Both
}
Write-Host 'E2E_READY'
