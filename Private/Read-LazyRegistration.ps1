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
        $entry.Version -notin @(1, 2) -or $entry.Command -isnot [string] -or
        $entry.Command -ine $Command -or $entry.Value -isnot [string] -or
        [string]::IsNullOrWhiteSpace($entry.Value) -or $entry.Type -isnot [string] -or $entry.Type -notin @('Module', 'Script')) {
        throw 'Invalid lazy-load registration.'
    }
    if ($entry.Type -eq 'Module' -and -not (Test-LazyRegistrationName $entry.Value)) {
        throw 'A module registration must contain a module name, not a path.'
    }
    return (ConvertTo-LazyTransferEntry $entry)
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

function Get-LazyActionKey {
    param($Entry)
    if ($Entry.Group) { return "group:$($Entry.Group)" }
    return $Entry.Command
}

function Test-LazyActionSnapshot {
    param($Cache, $Entry)
    $snapshot = $null
    return ($Cache.TryGetValue((Get-LazyActionKey $Entry), [ref]$snapshot) -and
        $snapshot.Type -ceq $Entry.Type -and $snapshot.Value -ceq $Entry.Value)
}

function Set-LazyActionSnapshot {
    param($Cache, $Entry)
    $Cache[(Get-LazyActionKey $Entry)] = @{ Type=$Entry.Type; Value=$Entry.Value }
}

$script:ApprovedLazyActions = [System.Collections.Generic.Dictionary[string,object]]::new(
    [StringComparer]::OrdinalIgnoreCase
)

function Test-LazyActionApproved {
    param($Entry)
    return (Test-LazyActionSnapshot $script:ApprovedLazyActions $Entry)
}

function Set-LazyActionApproval {
    param($Entry)
    Set-LazyActionSnapshot $script:ApprovedLazyActions $Entry
}

function Format-LazyAction {
    param($Entry)
    # JSON escaping prevents control characters in a registration from altering
    # the terminal display or hiding what the user is being asked to approve.
    $value = ConvertTo-Json -InputObject $Entry.Value -Compress -EscapeHandling EscapeNonAscii
    if ($Entry.Type -eq 'Module') { return "Import-Module -Name $value -Global" }
    return $value
}

function Read-LazyApprovalKey {
    # PSReadLine is already inside a key handler; do not recursively call ReadLine.
    return [Console]::ReadKey($true)
}

function Request-LazyLoadApproval {
    param($Entry)
    if (Test-LazyActionApproved $Entry) { return $true }
    Write-Host "LazyPS: Approve $($Entry.Command) for this session?"
    if ($Entry.Group) { Write-Host "  Group: $($Entry.Group)" }
    Write-Host "  $(Format-LazyAction $Entry)"
    Write-Host '[y/N]: ' -NoNewline
    $key = Read-LazyApprovalKey
    if ($key.KeyChar -cin @('y', 'Y') -and
        -not ($key.Modifiers -band ([ConsoleModifiers]::Control -bor [ConsoleModifiers]::Alt))) {
        Write-Host 'y'
        Set-LazyActionApproval $Entry
        return $true
    }
    Write-Host 'n'
    return $false
}
