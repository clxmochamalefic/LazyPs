BeforeDiscovery {
    Import-Module "$PSScriptRoot/../lazyps.psd1" -Force
}
Describe 'Lazy registration trust' {
    InModuleScope lazyps {
        BeforeEach {
            Mock Get-PreferencePath { (Get-PSDrive TestDrive).Root }
            Mock Test-LazyElevatedSession { $false }
            $script:ApprovedLazyActions.Clear()
        }
        It 'stores declarative module data without a script' {
            Add-LazyLoad git -Module posh-git -Force
            (Read-LazyRegistration git).Type | Should -Be 'Module'
            Test-Path (Join-Path (Get-PSDrive TestDrive).Root 'git.ps1') | Should -BeFalse
        }
        It 'rejects paths as command and module names' {
            { Add-LazyLoad '../bad' -Module posh-git } | Should -Throw
            { Add-LazyLoad git -Module '../bad' } | Should -Throw
        }
        It 'does not trust custom actions until explicitly approved' {
            Add-LazyLoad foo -LazyCallCommand 'Write-Output first' -Force
            (Test-LazyActionApproved (Read-LazyRegistration foo)) | Should -BeFalse
            Approve-LazyLoad foo -Confirm:$false
            (Test-LazyActionApproved (Read-LazyRegistration foo)) | Should -BeTrue
            (Test-LazyActionApproved @{ Command='foo'; Type='Script'; Value='Write-Output changed' }) | Should -BeFalse
        }
        It 'asks for approval once for a module action' {
            Add-LazyLoad git -Module posh-git -Force
            Mock Read-LazyApprovalKey { [ConsoleKeyInfo]::new('y', [ConsoleKey]::Y, $false, $false, $false) }
            $entry = Read-LazyRegistration git
            Request-LazyLoadApproval $entry | Should -BeTrue
            Request-LazyLoadApproval $entry | Should -BeTrue
            Should -Invoke Read-LazyApprovalKey -Exactly -Times 1
        }
        It 'does not cache a denied action' {
            Add-LazyLoad foo -LazyCallCommand 'Write-Output first' -Force
            Mock Read-LazyApprovalKey { [ConsoleKeyInfo]::new([char]13, [ConsoleKey]::Enter, $false, $false, $false) }
            $entry = Read-LazyRegistration foo
            Request-LazyLoadApproval $entry | Should -BeFalse
            Test-LazyActionApproved $entry | Should -BeFalse
        }
        It 'does not approve Ctrl+Y' {
            Add-LazyLoad foo -LazyCallCommand 'Write-Output first' -Force
            Mock Read-LazyApprovalKey { [ConsoleKeyInfo]::new([char]25, [ConsoleKey]::Y, $false, $false, $true) }
            Request-LazyLoadApproval (Read-LazyRegistration foo) | Should -BeFalse
        }
        It 'requires approval for a changed action type or value' {
            $entry = @{ Command='foo'; Type='Module'; Value='posh-git' }
            Set-LazyActionApproval $entry
            $entry.Value = 'different-module'
            Test-LazyActionApproved $entry | Should -BeFalse
            Test-LazyActionApproved @{ Command='foo'; Type='Script'; Value='posh-git' } | Should -BeFalse
        }
        It 'shares a group only for identical action snapshots' {
            Add-LazyLoad @('node','npm') -Trigger Execute -Group mise -LazyCallCommand 'Write-Host test' -Force
            Set-LazyActionApproval (Read-LazyRegistration node)
            Test-LazyActionApproved (Read-LazyRegistration npm) | Should -BeTrue
            $other = Read-LazyRegistration npm
            $other.Value = 'Write-Host changed'
            Test-LazyActionApproved $other | Should -BeFalse
            $other.Value = 'Write-Host test'
            $other.Group = 'different'
            Test-LazyActionApproved $other | Should -BeFalse
        }
        It 'defaults legacy JSON to completion only' {
            @{ Version=1; Command='oldjson'; Type='Script'; Value='Write-Host old' } |
                ConvertTo-Json | Set-Content (Join-Path (Get-PSDrive TestDrive).Root 'oldjson.json')
            (Read-LazyRegistration oldjson).Trigger | Should -Be Completion
        }
        It 'rejects invalid triggers and group names' {
            { Add-LazyLoad foo -Module posh-git -Trigger Invalid } | Should -Throw
            { Add-LazyLoad foo -Module posh-git -Group '../bad' } | Should -Throw
        }
        It 'does not read legacy script registrations' {
            Set-Content (Join-Path (Get-PSDrive TestDrive).Root 'old.ps1') 'throw "never execute"'
            Read-LazyRegistration old | Should -BeNullOrEmpty
        }
        It 'refuses approval in an elevated session' {
            Mock Test-LazyElevatedSession { $true }
            { Approve-LazyLoad foo -Confirm:$false } | Should -Throw
        }
    }
}
