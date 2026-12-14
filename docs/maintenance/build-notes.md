# Desktop builds

Run `build-package.bat` from the checkout. For a custom setup, set these
environment variables in the same terminal before building.

| Variable | Folder |
| --- | --- |
| `MME_VS_ROOT` | Visual Studio with x64 C++, CMake and Ninja |
| `MME_GAME_ROOT` | Skyrim with the Papyrus compiler and sources |
| `MME_MO2_ROOT` | MO2 instance with the original MME scripts mod |
| `MME_TNTR_ROOT` | Trap resources containing TNTR.esp |
| `MME_DEFEAT_POSES` | Folder with both DefeatEstrusExhausted HKX files |

Keep the original Oninus Lactis NG files in `Reference mods/oninus lactis ng`
for the Milk Leaks builder. Reference mods, compiled scripts, local editor
settings and build outputs stay out of Git.

## Before publishing

- Check the version in `fomod/info.xml` against the README and release name.
  Keep both FOMOD XML files free of encoding declarations. An older declaration
  broke Vortex even though the XML parsed correctly.
- Follow the [regression checks](regression-checks.md). Compare the uploaded
  asset's SHA-256 with the tested archive. Keep the previous ZIP until verified.
- For the external bundle layout, see [Skyrim.Net](../../SkyrimNet/README.md).

## Recovery

The December 11 cleanup index is local to the development machine at
`backups/cleanup-20261211/recovery-index.json`. It records original paths,
counts and hashes for the nine recovery archives. Extract into a separate
folder and compare before restoring. Historical inventories remain in Git
at `8a0be50f`. They describe that checkout only.
