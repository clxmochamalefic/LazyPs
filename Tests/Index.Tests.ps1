BeforeAll {
    Import-Module "$PSScriptRoot/../lazyps.psd1" -Force
}
Describe 'Completion registration index' {
    InModuleScope lazyps {
        BeforeEach {
            Mock Get-PreferencePath { $TestDrive }
            $script:LazyIndexRefreshMilliseconds = 60000
            Reset-LazyRegistrationIndex
        }
        It 'caches misses without repeating directory reads' {
            Mock Get-ChildItem { @() }
            Test-LazyRegistrationCandidate 'unknown' | Should -BeFalse
            Test-LazyRegistrationCandidate 'other' | Should -BeFalse
            Should -Invoke Get-ChildItem -Times 1 -Exactly
        }
        It 'finds both legacy and JSON registrations after refresh' {
            Set-Content (Join-Path $TestDrive 'legacy.ps1') '# inert'
            Set-Content (Join-Path $TestDrive 'modern.json') '{}'
            Test-LazyRegistrationCandidate legacy | Should -BeTrue
            Test-LazyRegistrationCandidate modern | Should -BeTrue
            Test-LazyRegistrationCandidate newcommand | Should -BeFalse
            Set-Content (Join-Path $TestDrive 'newcommand.json') '{}'
            Reset-LazyRegistrationIndex
            Test-LazyRegistrationCandidate newcommand | Should -BeTrue
        }
        It 'falls back to the loader when enumeration fails' {
            Mock Get-ChildItem { throw 'unavailable' }
            Test-LazyRegistrationCandidate git | Should -BeTrue
        }
    }
}
