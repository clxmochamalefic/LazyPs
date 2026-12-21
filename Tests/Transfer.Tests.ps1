BeforeAll {
    Import-Module "$PSScriptRoot/../lazyps.psd1" -Force
}
Describe 'Configuration transfer' {
    InModuleScope lazyps {
        BeforeEach {
            $script:TransferRoot = Join-Path $TestDrive ([guid]::NewGuid().ToString())
            New-Item -ItemType Directory -Path $script:TransferRoot | Out-Null
            Mock Get-PreferencePath { $script:TransferRoot }
        }
        It 'round-trips legacy content as inert JSON' {
            Set-Content (Join-Path $script:TransferRoot 'git.ps1') 'throw "not executed"'
            $backup = Join-Path $TestDrive 'backup.json'
            Export-LazyLoad $backup
            Remove-Item (Join-Path $script:TransferRoot 'git.ps1')
            Import-LazyLoad $backup
            $entry = Get-Content (Join-Path $script:TransferRoot 'git.json') -Raw | ConvertFrom-Json
            $entry.Type | Should -Be 'Script'
            $entry.Value | Should -Match 'not executed'
            Test-Path (Join-Path $script:TransferRoot 'git.ps1') | Should -BeFalse
        }
        It 'rejects the whole document before writing when an entry is invalid' {
            $backup = Join-Path $TestDrive 'invalid.json'
            @{ Version=1; Registrations=@(
                @{ Version=1; Command='git'; Type='Module'; Value='posh-git' },
                @{ Version=1; Command='../bad'; Type='Script'; Value='x' }
            ) } | ConvertTo-Json -Depth 5 | Set-Content $backup
            { Import-LazyLoad $backup } | Should -Throw
            Test-Path (Join-Path $script:TransferRoot 'git.json') | Should -BeFalse
        }
        It 'does not write with WhatIf' {
            $backup = Join-Path $TestDrive 'whatif.json'
            @{ Version=1; Registrations=@(@{ Version=1; Command='git'; Type='Module'; Value='posh-git' }) } |
                ConvertTo-Json -Depth 5 | Set-Content $backup
            Import-LazyLoad $backup -WhatIf
            Test-Path (Join-Path $script:TransferRoot 'git.json') | Should -BeFalse
        }
    }
}
