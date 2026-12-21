# Completion index

```powershell
Enable-LazyLoad -IndexRefreshMilliseconds 2000
```

The index is populated on the first relevant Tab press and refreshed at most
once per interval (default two seconds). A negative lookup avoids per-command
filesystem checks. Existing candidates still pass through the normal loader
and its point-of-use checks; neither code nor trust decisions are cached here.

Registration changes made by other sessions may take up to the configured
interval to appear. Re-run `Enable-LazyLoad` to invalidate the index immediately.
A zero interval refreshes on every candidate lookup. Index errors fall back to
the loader rather than blocking normal completion.

Use `Tests/Measure-LazyIndex.ps1` in a fresh PowerShell session to compare
cached and uncached negative lookups; it is a microbenchmark, not a full
interactive completion benchmark. Startup and actual key-to-completion latency
should also be measured on the target machine.
