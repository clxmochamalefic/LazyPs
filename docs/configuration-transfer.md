# Configuration transfer

```powershell
Export-LazyLoad ./lazyps-backup.json
Import-LazyLoad ./lazyps-backup.json -WhatIf
Import-LazyLoad ./lazyps-backup.json -ConflictAction Skip
```

The version 1 transfer format contains registration data (command, type, value),
not approval metadata. Legacy scripts are exported as inert custom-action text.
Import validates every entry before writing JSON registrations. It never
executes actions and does not overwrite legacy script files. Conflict handling
defaults to Fail; Skip and Overwrite are explicit alternatives (Overwrite replaces
the JSON registration, leaving any legacy file untouched).

The hardened loader from issue #1 is required for imported JSON registrations
to become usable. Both module and custom actions require approval in the receiving session, requested on the first matching Tab press or explicitly via Approve-LazyLoad. On 0.1.0, imported JSON is intentionally inert. I/O errors during writing
can leave earlier registrations written; transactional rollback is future work.
