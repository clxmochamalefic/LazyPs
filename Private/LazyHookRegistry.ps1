# Co-developed by cocoalix and Sauvagesse Etoile (ChatGPT).

$script:LazyHookRegistry = @{}

function Get-LazyHookTriggers {
    param([string]$Trigger)
    if ($Trigger -eq 'Both') { return @('Completion','Execute') }
    return $Trigger
}

function Get-LazyHookChord {
    param([string]$Trigger)
    if ($Trigger -eq 'Completion') { return 'Tab' }
    return 'Enter'
}

function Get-LazyHookName {
    param([string]$Trigger)
    if ($Trigger -eq 'Completion') { return 'LazyPS' }
    return 'LazyPSExecute'
}

function Get-LazyHookBinding {
    param([string]$Chord)
    Get-PSReadLineKeyHandler -Chord $Chord -ErrorAction Stop
}

function Get-LazyHookEditMode {
    $mode = [string](Get-PSReadLineOption).EditMode
    # Get-PSReadLineKeyHandler does not expose both Vi key maps or custom
    # scriptblocks. Fail closed rather than guessing which binding to restore.
    if ($mode -notin @('Windows','Emacs')) {
        throw "LazyPS hook management supports Windows and Emacs edit modes only (current: $mode)."
    }
    return $mode
}

function Test-LazyOwnedHook {
    param($Binding, [string]$Trigger)
    return ($null -ne $Binding -and $Binding.Function -eq (Get-LazyHookName $Trigger) -and
        [string]$Binding.Group -eq 'Custom')
}

function Enable-LazyHookBinding {
    param([string[]]$Triggers)
    $mode = Get-LazyHookEditMode
    $pending = @()
    # Preflight all requested bindings before changing either key.
    foreach ($trigger in $Triggers) {
        $chord = Get-LazyHookChord $trigger
        $binding = Get-LazyHookBinding $chord
        if ($script:LazyHookRegistry.ContainsKey($trigger)) {
            $saved = $script:LazyHookRegistry[$trigger]
            if ($saved.Mode -ne $mode) { throw 'Restore the original PSReadLine edit mode before changing LazyPS hooks.' }
            if (Test-LazyOwnedHook $binding $trigger) { continue }
            # Another component replaced our handler; do not overwrite it.
            throw "The $chord binding changed since LazyPS enabled it. Disable the hook before enabling it again."
        }
        if ($binding -and [string]$binding.Group -eq 'Custom') {
            throw "LazyPS will not replace the custom $chord handler because PSReadLine cannot restore its scriptblock. Remove or rebind it explicitly first."
        }
        if ($trigger -eq 'Execute' -and $binding -and $binding.Function -notin @('AcceptLine','ValidateAndAcceptLine')) {
            throw "LazyPS will not replace the nonstandard Enter binding '$($binding.Function)'."
        }
        $pending += @{ Trigger=$trigger; Chord=$chord; Mode=$mode; Original=$binding.Function }
    }

    $installed = @()
    try {
        foreach ($item in $pending) {
            if ($item.Trigger -eq 'Completion') {
                Set-PSReadLineKeyHandler -Chord Tab -BriefDescription 'LazyPS' -ErrorAction Stop `
                    -Description 'Load registrations before command completion' -ScriptBlock {
                        param($key, $arg)
                        Invoke-LazyLoadHook -Key $key -Arg $arg -Trigger Completion
                    }
            } else {
                Set-PSReadLineKeyHandler -Chord Enter -BriefDescription 'LazyPSExecute' -ErrorAction Stop `
                    -Description 'Load registrations before accepting command line' -ScriptBlock {
                        param($key, $arg)
                        $accept = $script:LazyHookRegistry['Execute'].Original
                        if ($accept -eq 'ValidateAndAcceptLine') {
                            Invoke-LazyLoadHook -Key $key -Arg $arg -Trigger Execute -AcceptFunction ValidateAndAcceptLine
                        } else {
                            Invoke-LazyLoadHook -Key $key -Arg $arg -Trigger Execute
                        }
                    }
            }
            $script:LazyHookRegistry[$item.Trigger] = $item
            $installed += $item.Trigger
        }
    } catch {
        foreach ($trigger in $installed) { Disable-LazyHookBinding @($trigger) }
        throw
    }
}

function Disable-LazyHookBinding {
    param([string[]]$Triggers)
    foreach ($trigger in $Triggers) {
        if (-not $script:LazyHookRegistry.ContainsKey($trigger)) { continue }
        $saved = $script:LazyHookRegistry[$trigger]
        if ((Get-LazyHookEditMode) -ne $saved.Mode) {
            throw 'Restore the original PSReadLine edit mode before disabling LazyPS hooks.'
        }
        $binding = Get-LazyHookBinding $saved.Chord
        if (Test-LazyOwnedHook $binding $trigger) {
            if ($saved.Original) {
                Set-PSReadLineKeyHandler -Chord $saved.Chord -Function $saved.Original -ErrorAction Stop
            } else {
                Remove-PSReadLineKeyHandler -Chord $saved.Chord -ErrorAction Stop
            }
        } else {
            Write-Warning "The $($saved.Chord) binding was changed externally; leaving it untouched."
        }
        $script:LazyHookRegistry.Remove($trigger)
    }
}
