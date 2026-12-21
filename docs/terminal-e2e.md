# Interactive terminal E2E tests

The TypeScript suite exercises actual PowerShell/PSReadLine key bindings through node-pty (ConPTY on Windows) and reconstructs the VT screen with @xterm/headless. Each test uses a fresh process and temporary registration directory with deterministic local fixture commands and modules.

On Windows with PowerShell 7.7+ and Node.js 22:

```powershell
cd Tests/E2E
$env:LAZYPS_E2E_PWSH = (Get-Command pwsh).Source
npm ci
npm test
```

The suite verifies ordinary completion, approve/deny, one-time loading, module loading, failures, exact snapshot execution, cursor/suffix restoration and elevated-session policy.

The bootstrap overrides the private elevation predicate **only in the isolated test session** when necessary (hosted Windows runners can be elevated); it also exercises a forced elevated result. This verifies policy branches, not OS privilege detection. Production code has no test bypass.

The reusable GitHub Actions Test workflow includes these tests; manual publishing waits for them too. No credentials are used by tests.
