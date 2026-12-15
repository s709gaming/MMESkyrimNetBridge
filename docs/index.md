# MME Extensions documentation

The [README](../README.md) covers gameplay and installation.
[Requirements and recommended mods](../REQUIREMENTS.md) covers setup and optional integrations.

| Topic | Where to start |
| --- | --- |
| Compatibility | [MME overrides](compatibility/MME-Compatibility-Override.md) and [integration notes](compatibility/) |
| Development | [Papyrus API](developer/MMEExtensions-Modding-API.md), [milk fullness](Milk-Fullness-API.md), [SkyLink and SkyrimNet](developer/SkyLink-MCM.md), [menu catalog](developer/MCM-Catalog.md) |
| Maintenance | [Build notes](maintenance/build-notes.md), [regression checks](maintenance/regression-checks.md) and [implementation notes](maintenance/) |
| Releases | [Original MME fixes](Original-MME-Fixes.md) and [release notes](releases/) |
| Licenses | [nlohmann/json](licenses/nlohmann-json.txt) and [OAR API files](../extern/oar-api/) |

## Keeping the docs current

Keep player instructions in the README and recommended setup in REQUIREMENTS.md.
The installer includes the Markdown files in `compatibility/` and `developer/`,
the milk fullness reference and the bundled licenses. Keep the two root references
at their existing URLs so README links stay valid.

Store historical audits, measurements and one-off reports in `build/audits/`
at the repository root. Git ignores that directory. Keep build inputs and
regression fixtures in `tools/` so a clean checkout works without local reports.
