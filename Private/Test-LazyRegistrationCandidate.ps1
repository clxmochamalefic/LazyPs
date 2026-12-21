$script:LazyRegistrationIndex = $null
$script:LazyIndexExpires = 0L
$script:LazyIndexRefreshMilliseconds = 2000

function Reset-LazyRegistrationIndex {
    $script:LazyRegistrationIndex = $null
    $script:LazyIndexExpires = 0L
}

function Test-LazyRegistrationCandidate {
    param([string]$Command)

    if ($Command -notmatch '^[a-zA-Z0-9_][a-zA-Z0-9_.-]*\z') { return $false }
    $now = [Environment]::TickCount64
    if ($null -eq $script:LazyRegistrationIndex -or $now -ge $script:LazyIndexExpires) {
        $index = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        try {
            $path = Get-PreferencePath
            if (Test-Path -LiteralPath $path -PathType Container -ErrorAction Stop) {
                foreach ($file in Get-ChildItem -LiteralPath $path -File -ErrorAction Stop) {
                    if ($file.Extension -in @('.ps1', '.json')) { [void]$index.Add($file.BaseName) }
                }
            }
        } catch {
            # On an index error, fall back to the original loader.
            Reset-LazyRegistrationIndex
            return $true
        }
        $script:LazyRegistrationIndex = $index
        $script:LazyIndexExpires = $now + $script:LazyIndexRefreshMilliseconds
    }
    return $script:LazyRegistrationIndex.Contains($Command)
}
