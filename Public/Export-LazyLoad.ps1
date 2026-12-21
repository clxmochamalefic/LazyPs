function Export-LazyLoad {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory,Position=0)][string]$Path, [switch]$Force)

    $destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    if (Test-Path -LiteralPath $destination) {
        if (-not $Force) { throw "Destination already exists: $destination (use -Force to replace)." }
        if ((Get-Item -LiteralPath $destination).Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw 'Linked destinations are not supported.'
        }
    }
    $entries = [System.Collections.Generic.List[object]]::new()
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $root = Get-PreferencePath
    if (Test-Path -LiteralPath $root -PathType Container) {
        foreach ($file in Get-ChildItem -LiteralPath $root -File -Filter '*.json') {
            if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Linked registrations are not supported.' }
            $entry = ConvertTo-LazyTransferEntry (Get-Content -LiteralPath $file.FullName -Raw -ErrorAction Stop |
                ConvertFrom-Json -AsHashtable -ErrorAction Stop)
            if ($entry.Command -ine $file.BaseName -or -not $seen.Add($entry.Command)) { throw 'Inconsistent registration name.' }
            $entries.Add($entry)
        }
        foreach ($file in Get-ChildItem -LiteralPath $root -File -Filter '*.ps1') {
            if ($seen.Contains($file.BaseName)) { continue }
            if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Linked registrations are not supported.' }
            $entry = ConvertTo-LazyTransferEntry @{
                Version=1; Command=$file.BaseName; Type='Script'
                Value=(Get-Content -LiteralPath $file.FullName -Raw -ErrorAction Stop)
            }
            [void]$seen.Add($entry.Command)
            $entries.Add($entry)
        }
    }
    $data = @{ Version=1; Registrations=$entries.ToArray() }
    if ($PSCmdlet.ShouldProcess($destination, 'Export LazyPS configuration')) {
        $data | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $destination -Encoding utf8 -ErrorAction Stop
    }
}
