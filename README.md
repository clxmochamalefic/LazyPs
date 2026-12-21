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

Custom PowerShell actions can be registered explicitly:

```powershell
Add-LazyLoad -BaseCommand mise -LazyCallCommand 'Write-Verbose "custom action"'
```

The first Tab press for an unloaded registered command displays its action
and asks for session-only approval (both module and custom actions).
Press Y to approve, or N, Enter, or Escape to decline and continue normal
completion. A declined action remains unapproved and may be requested again
on a subsequent Tab. Successful loads are not repeated in that session.
Alternatively, approve explicitly with `Approve-LazyLoad mise` before Tab.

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
