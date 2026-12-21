# lazyps

a lazy-load module for PowerShell.

## Dependencies

7.7.0 or higher

## Installation

```powershell
Install-Module lazyps -Scope CurrentUser
```

## Usage

### Add a lazy-load module

```powershell
Add-LazyLoad -BaseCommand git -Module posh-git
```

Custom PowerShell actions are explicit and require approval of the exact contents
in each session:

```powershell
Add-LazyLoad -BaseCommand mise -LazyCallCommand 'Write-Verbose "custom action"'
Approve-LazyLoad mise
```

Registrations are versioned JSON data. Legacy 0.1.0 `.ps1` registrations are
not executed; review and re-register them explicitly. No automatic migration
executes legacy scripts.

Lazy loading is disabled in elevated and unsupported sessions. Module
registrations still rely on the trustworthiness of installed modules and the
PowerShell module search path. Custom actions run with full session privileges;
approval is not a sandbox or protection against an attacker already controlling
the same user or process. Do not auto-approve mutable actions in your profile.

### trap `<Tab>` key input

```powershell
Enable-LazyLoad
```
