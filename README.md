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

### Lazy runtime activation

Register several executable names with one action and a shared group:

```powershell
Add-LazyLoad -BaseCommand @('node','npm','npx','dotnet') `
    -LazyCallCommand '$activation = & mise activate pwsh | Out-String; if ($LASTEXITCODE -ne 0) { throw "mise activation failed" }; Invoke-Expression $activation' `
    -Trigger Execute -Group mise
```

The first matching Enter prompts for approval before the original command
runs. Declining or failing leaves the original input editable, without
executing it. A group shares approval and successful initialization only
when the action type and exact text match. Use the same action for all
members of a group. Use `Completion` (default), `Execute`, or `Both`.
Registrations are explicit: no mise process is spawned to discover
commands on each Enter. The example trusts the installed mise executable
and its generated script; use mise's normal project config trust controls.

Only direct interactive pipeline commands are detected, not commands
inside scripts, nested expressions, dynamic invocations or conditionals.
Explicit paths are not matched. In elevated/unsupported sessions lazy
loading is skipped. Custom actions should use explicit global functions
for persistent definitions and process environment variables for PATH.

Version 1 JSON registrations continue to default to Completion. New
registrations use version 2 and preserve trigger and group in exports.
Older LazyPS releases cannot read version 2 registrations.

### Enable Tab and Enter hooks

```powershell
Enable-LazyLoad
```

## Authors

- cocoalix — Creator and Maintainer
- Sauvagesse Etoile (ChatGPT) — AI Co-developer
