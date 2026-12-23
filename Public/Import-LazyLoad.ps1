function Import-LazyLoad {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory,Position=0)][string]$Path,
        [ValidateSet('Fail','Skip','Overwrite')][string]$ConflictAction='Fail'
    )
    $data = Get-Content -LiteralPath $Path -Raw -ErrorAction Stop | ConvertFrom-Json -AsHashtable -ErrorAction Stop
    if ($data -isnot [System.Collections.IDictionary] -or ($data.Version -isnot [int] -and $data.Version -isnot [long]) -or $data.Version -ne 1 -or
        $data.Registrations -isnot [array]) { throw 'Invalid LazyPS transfer document.' }

    $root = Get-PreferencePath
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $pending = [System.Collections.Generic.List[object]]::new()
    # Validate the entire document and conflicts before writing anything.
    foreach ($rawEntry in $data.Registrations) {
        $entry = ConvertTo-LazyTransferEntry $rawEntry
        if (-not $seen.Add($entry.Command)) { throw "Duplicate command: $($entry.Command)" }
        $target = Join-Path $root "$($entry.Command).json"
        $legacy = Join-Path $root "$($entry.Command).ps1"
        if ((Test-Path -LiteralPath $target) -or (Test-Path -LiteralPath $legacy)) {
            if ($ConflictAction -eq 'Fail') { throw "Registration already exists: $($entry.Command)" }
            if ($ConflictAction -eq 'Skip') { continue }
            if (Test-Path -LiteralPath $target) {
                if ((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint) {
                    throw 'Linked registration files are not supported.'
                }
            }
        }
        $pending.Add(@{ Path=$target; Entry=$entry })
    }

    foreach ($item in $pending) {
        if ($PSCmdlet.ShouldProcess($item.Path, 'Import registration data')) {
            Init
            $item.Entry | ConvertTo-Json -Depth 3 |
                Set-Content -LiteralPath $item.Path -Encoding utf8 -ErrorAction Stop
            # In the hardened loader, any changed action requires re-approval.
            $approvals = Get-Variable -Name ApprovedLazyActions -Scope Script -ErrorAction SilentlyContinue
            if ($null -ne $approvals) { [void]$approvals.Value.Remove((Get-LazyActionKey $item.Entry)) }
            if (Get-Command Reset-LazyRegistrationIndex -ErrorAction SilentlyContinue) { Reset-LazyRegistrationIndex }
        }
    }
}
