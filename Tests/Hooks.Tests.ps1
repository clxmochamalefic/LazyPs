BeforeDiscovery {
    Import-Module "$PSScriptRoot/../lazyps.psd1" -Force
}
Describe 'Hook opt-in and restoration' {
    BeforeAll {
        Import-Module PSReadLine
    }
    InModuleScope lazyps {
        BeforeEach {
            $script:LazyHookRegistry = @{}
            $script:TestBindings = @{
                Tab = [pscustomobject]@{ Function='Complete'; Group='Completion' }
                Enter = [pscustomobject]@{ Function='AcceptLine'; Group='Basic' }
            }
            Mock Get-PSReadLineOption { [pscustomobject]@{ EditMode='Emacs' } }
            Mock Get-PSReadLineKeyHandler { $script:TestBindings[[string]$Chord[0]] }
            Mock Set-PSReadLineKeyHandler {
                $name = [string]$Chord[0]
                if ($ScriptBlock) {
                    $script:TestBindings[$name] = [pscustomobject]@{ Function=$BriefDescription; Group='Custom' }
                } else {
                    $script:TestBindings[$name] = [pscustomobject]@{ Function=$Function; Group='Basic' }
                }
            }
            Mock Remove-PSReadLineKeyHandler { $script:TestBindings.Remove([string]$Chord[0]) }
        }
        It 'defaults to Completion and prints usage' {
            Mock Write-Host {}
            Enable-LazyLoad
            $script:TestBindings.Tab.Function | Should -Be LazyPS
            $script:TestBindings.Enter.Function | Should -Be AcceptLine
            Should -Invoke Write-Host -ParameterFilter { $Object -like '*LazyPS usage*' } -Times 1 -Exactly
        }
        It 'enables explicit Execute without touching Tab' {
            Enable-LazyLoad -Trigger Execute
            $script:TestBindings.Tab.Function | Should -Be Complete
            $script:TestBindings.Enter.Function | Should -Be LazyPSExecute
        }
        It 'enables cumulatively and restores each original binding' {
            Enable-LazyLoad -Trigger Completion
            Enable-LazyLoad -Trigger Execute
            Enable-LazyLoad -Trigger Both
            Disable-LazyLoad -Trigger Execute
            $script:TestBindings.Enter.Function | Should -Be AcceptLine
            $script:TestBindings.Tab.Function | Should -Be LazyPS
            Disable-LazyLoad -Trigger Completion
            $script:TestBindings.Tab.Function | Should -Be Complete
        }
        It 'refuses custom Enter before enabling Both' {
            $script:TestBindings.Enter = [pscustomobject]@{ Function='MyEnter'; Group='Custom' }
            { Enable-LazyLoad -Trigger Both } | Should -Throw
            $script:TestBindings.Tab.Function | Should -Be Complete
            $script:TestBindings.Enter.Function | Should -Be MyEnter
        }
        It 'leaves externally replaced bindings untouched' {
            Enable-LazyLoad -Trigger Execute
            $script:TestBindings.Enter = [pscustomobject]@{ Function='Other'; Group='Custom' }
            Disable-LazyLoad -Trigger Execute
            $script:TestBindings.Enter.Function | Should -Be Other
        }
        It 'restores an originally unbound key' {
            $script:TestBindings.Remove('Enter')
            Enable-LazyLoad -Trigger Execute
            Disable-LazyLoad -Trigger Execute
            $script:TestBindings.ContainsKey('Enter') | Should -BeFalse
        }
    }
}
