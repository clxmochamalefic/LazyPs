BeforeDiscovery {
    Import-Module "$PSScriptRoot/../lazyps.psd1" -Force
}
Describe 'Configuration transfer' {
    InModuleScope lazyps {
        BeforeEach {
            $script:TransferRoot = Join-Path (Get-PSDrive TestDrive).Root ([guid]::NewGuid().ToString())
            New-Item -ItemType Directory -Path $script:TransferRoot | Out-Null
            Mock Get-PreferencePath { $script:TransferRoot }
        }
        It 'round-trips legacy content as inert JSON' {
            Set-Content (Join-Path $script:TransferRoot 'git.ps1') 'throw "not executed"'
            $backup = Join-Path (Get-PSDrive TestDrive).Root 'backup.json'
            Export-LazyLoad $backup
            Remove-Item (Join-Path $script:TransferRoot 'git.ps1')
            Import-LazyLoad $backup
            $entry = Get-Content (Join-Path $script:TransferRoot 'git.json') -Raw | ConvertFrom-Json
            $entry.Type | Should -Be 'Script'
            $entry.Value | Should -Match 'not executed'
            Test-Path (Join-Path $script:TransferRoot 'git.ps1') | Should -BeFalse
        }
        It 'rejects the whole document before writing when an entry is invalid' {
            $backup = Join-Path (Get-PSDrive TestDrive).Root 'invalid.json'
            @{ Version=1; Registrations=@(
                @{ Version=1; Command='git'; Type='Module'; Value='posh-git' },
                @{ Version=1; Command='../bad'; Type='Script'; Value='x' }
            ) } | ConvertTo-Json -Depth 5 | Set-Content $backup
            { Import-LazyLoad $backup } | Should -Throw
            Test-Path (Join-Path $script:TransferRoot 'git.json') | Should -BeFalse
        }
        It 'round-trips trigger and group without approval' {
            Add-LazyLoad @('node','npm') -Trigger Execute -Group mise -LazyCallCommand 'Write-Host test'
            $backup = Join-Path (Get-PSDrive TestDrive).Root 'group.json'
            Export-LazyLoad $backup
            Remove-Item (Join-Path $script:TransferRoot 'node.json'),(Join-Path $script:TransferRoot 'npm.json')
            Import-LazyLoad $backup
            (Read-LazyRegistration node).Trigger | Should -Be Execute
            (Read-LazyRegistration npm).Group | Should -Be mise
            Test-LazyActionApproved (Read-LazyRegistration node) | Should -BeFalse
        }
        It 'does not write with WhatIf' {
            $backup = Join-Path (Get-PSDrive TestDrive).Root 'whatif.json'
            @{ Version=1; Registrations=@(@{ Version=1; Command='git'; Type='Module'; Value='posh-git' }) } |
                ConvertTo-Json -Depth 5 | Set-Content $backup
            Import-LazyLoad $backup -WhatIf
            Test-Path (Join-Path $script:TransferRoot 'git.json') | Should -BeFalse
        }
    }
}
