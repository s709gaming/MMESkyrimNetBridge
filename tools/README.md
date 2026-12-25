# Development tools

**Building the mod?** Start with the [build notes](../docs/maintenance/build-notes.md) and run `build-package.bat` from the repository root. The checked-in plugins already contain the vendor dialogue and leveling records. A normal build needs no manual xEdit steps.

| Task | Start here |
| --- | --- |
| Integrate another mod | [Papyrus example](examples/MMEStatusExample.psc) and [public API](../docs/developer/MMEExtensions-Modding-API.md) |
| Check a build | [Regression guide](../docs/maintenance/regression-checks.md) and [suite runner](run_regression.py) |
| Change patron dialogue | [Dialogue pools and tests](patron-encounter-builder/README.md) |
| Check the optional author kit | [Developer file staging](stage_developer_files.py) |
| Update a sound pool | [Generator](Generate-SoundPoolPas.ps1) and [contract checks](Test-ReactionSoundContracts.ps1) |
| Inspect the local Milk Spray prototype | [Test notes](spray-test/Testing.md) |

## Which files belong in a build?

- The `*-sdk` folders supply compiler declarations. Install the actual dependencies in Skyrim. Never deploy the shims.
- The `*-builder` projects edit specific plugin records. Back up the target plugin before using a builder or applying a `.pas` script in SSEEdit. The [reverse leveling audit](../docs/audits/reverse-leveling.md) records an earlier migration.
- The regression runner discovers tests in this folder. Keep test fixtures and their expected paths together.
- To update the JUGS overrides, preview `./tools/Sync-JugsCompatibilitySources.ps1 -JugsSource 'path/to/original/Scripts/Source' -WhatIf` from the repository root. Omitting `-WhatIf` writes patched sources into the JUGS installer choice. Review them before rebuilding.

Use the [documentation index](../docs/index.md) for integrations, maintenance and historical investigations.
