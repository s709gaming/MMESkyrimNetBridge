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
for the Milk Leaks builder. The installer ZIP is written to `dist/MME Extensions.zip`.
Build output, including the root `Scripts/` folder, stays local. Some optional
FOMOD choices track compiled scripts alongside their source. Keep those pairs
and their build manifests together.

The plugin builders target .NET 9. On a machine with only .NET 10, set
`$env:DOTNET_ROLL_FORWARD = 'Major'` in the build shell for that session.
For [Milk Magic testing](../../tools/spray-test/Testing.md), point `MME_MO2_ROOT`
at the MO2 instance with the movement animations. The prototype stays outside the installer.

## Before publishing

- Check the version in `fomod/info.xml` against `fomod/ModuleConfig.xml`, the packaged README and the release name.
  Keep both FOMOD XML files free of encoding declarations. An older declaration
  broke Vortex even though the XML parsed correctly.
- Run the [regression checks](regression-checks.md) on the exact ZIP you plan to upload.
  Record its SHA-256 with `Get-FileHash -Algorithm SHA256 'dist/MME Extensions.zip'`.
- Push the tested commit before creating the release tag. Check that the tag points
  to that commit and that the tagged installer version matches the ZIP. Recheck
  the target if the release started as a draft.
- Attach the tested ZIP and compare the uploaded asset’s SHA-256 with the local
  result. GitHub’s automatic source archives omit the compiled core scripts and DLL.
- For the external bundle layout, see [Skyrim.Net](../../SkyrimNet/README.md).
