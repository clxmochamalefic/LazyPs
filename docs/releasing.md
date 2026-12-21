# Release process

The `Test` workflow runs on pushes to master and pull requests. It installs a
checksum-verified copy of PowerShell 7.7.1, validates the manifest and script
syntax, and runs Pester 5.7.1. No publishing credential is passed to tests.

To publish a stable version:

1. Merge reviewed changes and set `ModuleVersion` in `lazyps.psd1`.
2. Create a package-scoped PowerShell Gallery key and register it as the
   repository Actions secret `PSGALLERY_API_KEY`.
3. In Actions, select **Publish to PowerShell Gallery**, choose **Run workflow**
   on master, and enter the exact manifest version (for example, 0.2.0).
4. The workflow runs tests again against the dispatched commit. Only if they
   pass, it stages an allowlist of package files, checks the requested version,
   and publishes with `Publish-PSResource`. An existing published version is
   not replaced. Review the run result on GitHub and verify the gallery package.

There is no publishing on pull requests, tags, or pushes. The secret is supplied
only to the explicit publish step; do not print or commit it. Configure a
protected GitHub environment with reviewer approval separately if desired.
Rotate or remove the gallery key when no longer needed.
