function Test-LazyRegistrationName {
    param([string]$Name)
    return ($Name -match '^[a-zA-Z0-9_][a-zA-Z0-9_.-]*\z' -and
        $Name -notmatch '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)')
}

function Read-LazyRegistration {
    param([string]$Command)
    if (-not (Test-LazyRegistrationName $Command)) { return }
    $path = Join-Path (Get-PreferencePath) "$Command.json"
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return }
    $item = Get-Item -LiteralPath $path -ErrorAction Stop
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw 'Linked registration files are not supported.'
    }
    $entry = Get-Content -LiteralPath $path -Raw -ErrorAction Stop | ConvertFrom-Json -AsHashtable -ErrorAction Stop
    if ($entry -isnot [System.Collections.IDictionary] -or
        ($entry.Version -isnot [long] -and $entry.Version -isnot [int]) -or
        $entry.Version -ne 1 -or $entry.Command -isnot [string] -or
        $entry.Command -ine $Command -or $entry.Value -isnot [string] -or
        [string]::IsNullOrWhiteSpace($entry.Value) -or $entry.Type -isnot [string] -or $entry.Type -notin @('Module', 'Script')) {
        throw 'Invalid lazy-load registration.'
    }
    if ($entry.Type -eq 'Module' -and -not (Test-LazyRegistrationName $entry.Value)) {
        throw 'A module registration must contain a module name, not a path.'
    }
    return $entry
}

function Test-LazyElevatedSession {
    # LazyPS 0.1 targets Windows; fail closed on unverified platforms.
    if (-not $IsWindows) { return $true }
    try {
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        try {
            return [Security.Principal.WindowsPrincipal]::new($identity).IsInRole(
                [Security.Principal.WindowsBuiltInRole]::Administrator)
        } finally { $identity.Dispose() }
    } catch { return $true }
}

$script:ApprovedLazyScripts = [System.Collections.Generic.Dictionary[string,string]]::new(
    [StringComparer]::OrdinalIgnoreCase
)

function Test-LazyScriptApproved {
    param([string]$Command, [string]$Value)
    $approved = ''
    return ($script:ApprovedLazyScripts.TryGetValue($Command, [ref]$approved) -and $approved -ceq $Value)
}
