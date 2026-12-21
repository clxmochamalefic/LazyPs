BeforeDiscovery {
    Import-Module "$PSScriptRoot/../lazyps.psd1" -Force
}
Describe 'Lazy registration trust' {
    InModuleScope lazyps {
        BeforeEach {
            Mock Get-PreferencePath { (Get-PSDrive TestDrive).Root }
            Mock Test-LazyElevatedSession { $false }
            $script:ApprovedLazyScripts.Clear()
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
            Test-LazyScriptApproved foo 'Write-Output first' | Should -BeFalse
            Approve-LazyLoad foo -Confirm:$false
            Test-LazyScriptApproved foo 'Write-Output first' | Should -BeTrue
            Test-LazyScriptApproved foo 'Write-Output changed' | Should -BeFalse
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
