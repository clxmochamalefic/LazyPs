function ConvertTo-LazyTransferEntry {
    param($Entry)
    if ($Entry -isnot [System.Collections.IDictionary] -or
        ($Entry.Version -isnot [int] -and $Entry.Version -isnot [long]) -or $Entry.Version -notin @(1, 2) -or $Entry.Command -isnot [string] -or
        $Entry.Command -notmatch '^[a-zA-Z0-9_][a-zA-Z0-9_.-]*\z' -or
        $Entry.Command -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)' -or
        $Entry.Type -isnot [string] -or $Entry.Type -notin @('Module','Script') -or
        $Entry.Value -isnot [string] -or [string]::IsNullOrWhiteSpace($Entry.Value)) {
        throw 'Invalid registration in transfer data.'
    }
    if ($Entry.Type -eq 'Module' -and ($Entry.Value -notmatch '^[a-zA-Z0-9_][a-zA-Z0-9_.-]*\z' -or
        $Entry.Value -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)')) {
        throw 'Invalid module name in transfer data.'
    }
    # Copy only supported fields. Never serialize or import approval metadata.
    if ($Entry.Version -eq 1) {
        return @{ Version=1; Command=$Entry.Command; Type=$Entry.Type; Value=$Entry.Value; Trigger='Completion'; Group='' }
    }
    if ($Entry.Trigger -isnot [string] -or $Entry.Trigger -notin @('Completion','Execute','Both') -or
        $Entry.Group -isnot [string] -or ($Entry.Group -ne '' -and -not (Test-LazyRegistrationName $Entry.Group))) {
        throw 'Invalid trigger or group in registration.'
    }
    return @{ Version=2; Command=$Entry.Command; Type=$Entry.Type; Value=$Entry.Value; Trigger=$Entry.Trigger; Group=$Entry.Group }
}
