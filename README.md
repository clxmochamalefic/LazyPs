# lazyps

a lazy-load module for PowerShell.

## Dependencies

7.7.0 or higher

## Installation

```powershell
Install-Module lazyps -Scope CurrentUser
```

## Usage

### Add lazy-load module

```powershell
Add-LazyModule -BaseCommand <ModuleName> -LazyCallCommand <CommandName>

# e.g.
Add-LazyModule -BaseCommand git -LazyCallCommand 'Import-Module posh-git'
```

### trap `<Tab>` key input

```powershell
Enable-LazyLoad
```
