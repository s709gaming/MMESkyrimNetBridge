# MME Extensions documentation

The [README](../README.md) covers gameplay and installation.
[Requirements and recommended mods](../REQUIREMENTS.md) covers setup and optional integrations.

| Topic | Where to start |
| --- | --- |
| Compatibility | [MME overrides](compatibility/MME-Compatibility-Override.md) and [integration notes](compatibility/) |
| Development | [Papyrus API](developer/MMEExtensions-Modding-API.md), [milk fullness](Milk-Fullness-API.md), [SkyLink and SkyrimNet](developer/SkyLink-MCM.md), [menu catalog](developer/MCM-Catalog.md) |
| Maintenance | [Build notes](maintenance/build-notes.md), [regression checks](maintenance/regression-checks.md) and [implementation notes](maintenance/) |
| Audits | [Historical findings and test evidence](audits/index.md) |
| Releases | [Original MME fixes](Original-MME-Fixes.md) and [release notes](releases/) |
| Licenses | [nlohmann/json](licenses/nlohmann-json.txt) and [OAR API files](../extern/oar-api/) |

## Keeping the docs current

Keep player instructions in the README and recommended setup in REQUIREMENTS.md.
The installer includes the Markdown files in `compatibility/` and `developer/`,
the milk fullness reference and the bundled licenses. Keep the two root references
at their existing URLs so README links stay valid.

Keep investigations that explain a decision or document a reproducible
regression in `docs/audits/`. Link them from the audit index. They stay out of
release ZIPs. Put generated inventories, raw measurements and one-off reports
in the Git-ignored `build/audits/`. Keep required inputs and fixtures in `tools/`.
