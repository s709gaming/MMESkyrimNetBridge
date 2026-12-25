# Modding MME Extensions

For installation, see [requirements](../REQUIREMENTS.md) and [gameplay](../README.md). For development, choose the code that matches your target.

| Target | Source and notes | Shared follower limit |
| --- | --- | --- |
| [Published 2.1.0 Beta](https://github.com/s709gaming/MMESkyrimNetBridge/releases/tag/v2.1.0-beta) | [Beta source](https://github.com/s709gaming/MMESkyrimNetBridge/tree/3d80ae084d9af5cac1a290e8b1659b5daa490e50) · [Release notes](releases/CHANGELOG-2.1.0-BETA-1.md) | 10 NPCs |
| Development on `main` | [Changes since the beta](releases/WHATS-NEW-SINCE-BETA-1.md) · [Full working changelog](releases/CHANGELOG-2.1.0.md) | 19 NPCs |

The original beta tag points to earlier code. To compile against the installed mod, use the matching installer ZIP. Add `Developer/CompilerOnly` to the Papyrus compiler import path. Keep it outside Skyrim’s Data folder.

## Integrate another mod

1. Start with the [Papyrus example](../tools/examples/MMEStatusExample.psc) and the [public API](developer/MMEExtensions-Modding-API.md). Check `MMEExtensionsAPI.GetAPIVersion()` before calling a newer function.
2. Use the [fullness reference](Milk-Fullness-API.md), [follower orders](developer/Milk-Maid-Followers.md) or [patron encounters](developer/Patron-Encounters.md) for the feature you need.
3. Check [original MME overrides](compatibility/MME-Compatibility-Override.md) and [optional integrations](compatibility/) before replacing another script.

## Find the right project files

| Task | Reference |
| --- | --- |
| Build and test | [Desktop build](maintenance/build-notes.md) · [Regression checks](maintenance/regression-checks.md) · [Tools](../tools/README.md) |
| Read or change settings | [MCP guide](developer/SkyLink-MCM.md) · [MCM catalog](developer/MCM-Catalog.md) |
| Extend SkyrimNet | [Actor status](developer/SkyrimNet-Actor-Status.md) · [Narration routing](developer/Narration-Reaction-Routing.md) · [External bundle](../SkyrimNet/README.md) |
| Investigate behavior | [Original MME fixes](Original-MME-Fixes.md) · [Maintenance notes](maintenance/) · [Historical audits](audits/index.md) |
| Maintain documentation | [Writing style](maintenance/structured-shorthand-markdown.md) · [Licenses](licenses/) · [OAR API](../extern/oar-api/) |

## Where new files go

Keep player instructions in the README and setup choices in REQUIREMENTS.md. The installer includes the Markdown files under `compatibility/` and `developer/`, the fullness reference and bundled licenses. Verify links inside the ZIP as well as on GitHub.

Keep current implementation notes in `maintenance/`. Link past decisions and reproducible test evidence from the [audit index](audits/index.md). Put generated reports in ignored `build/audits/` and required test inputs in `tools/`.
