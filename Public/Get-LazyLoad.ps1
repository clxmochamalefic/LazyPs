function Get-LazyLoad {
    [CmdletBinding()]
    param([Parameter(Position=0)][Alias('Base','Key')][string]$BaseCommand)
    if ($BaseCommand) {
        if (-not (Test-LazyRegistrationName $BaseCommand)) { throw 'Invalid command name.' }
        $entry = Read-LazyRegistration $BaseCommand
        if ($null -ne $entry) { [pscustomobject]$entry }
        return
    }
    $path = Get-PreferencePath
    if (-not (Test-Path -LiteralPath $path -PathType Container)) { return }
    foreach ($file in Get-ChildItem -LiteralPath $path -Filter '*.json' -File) {
        try {
            $entry = Read-LazyRegistration $file.BaseName
            if ($null -ne $entry) { [pscustomobject]$entry }
        } catch { Write-Warning "Invalid registration '$($file.BaseName)': $_" }
    }
}
Set-Alias getlazy Get-LazyLoad
