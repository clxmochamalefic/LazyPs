param([ValidateRange(1,1000000)][int]$Iterations = 1000)
$module = Import-Module "$PSScriptRoot/../lazyps.psd1" -Force -PassThru
& $module {
    param($Iterations)
    $path = Get-PreferencePath
    $name = [guid]::NewGuid().ToString()
    $direct = Measure-Command {
        foreach ($i in 1..$Iterations) {
            $null = Test-Path -LiteralPath (Join-Path $path "$name.ps1") -PathType Leaf
        }
    }
    Reset-LazyRegistrationIndex
    $null = Test-LazyRegistrationCandidate $name
    $cached = Measure-Command {
        foreach ($i in 1..$Iterations) { $null = Test-LazyRegistrationCandidate $name }
    }
    [pscustomobject]@{ Iterations=$Iterations; DirectMilliseconds=$direct.TotalMilliseconds; CachedMilliseconds=$cached.TotalMilliseconds }
} $Iterations
