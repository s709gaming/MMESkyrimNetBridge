# Skyrim.Net integration

The installer includes the bundle automatically. Skyrim.Net is optional.
The minimum supported version is listed in `manifest.json`.

- Edit voice interactions in `actions/` and NPC context in `prompts/`.
- Edit general Milk Maid lore in `knowledge/`. Keep the pack name and entry key stable.
- Update the bundle version when changing content. It is separate from the mod version.

Run `build-package.ps1` from the project root. It checks the manifest and installs
the bundle under `SKSE/Plugins/SkyrimNet/external/s709gaming.mme-extensions/`.
Action filenames in the ZIP follow the lowercase action names.

After installing, restart Skyrim and look for **MME Extensions** under Installed
Plugins. If an action is missing, check the manifest and SkyrimNet.log.
