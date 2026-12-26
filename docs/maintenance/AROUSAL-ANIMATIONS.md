# Arousal Animations

MME Extensions ships five standalone humanoid animation clips for its three
arousal-reaction tiers. Female actors have a distinct clip at every tier. Male
tier 3 intentionally reuses the male tier-2 clip.

The base install needs all five clips, `FNIS_MMEExtensionsArousal_List.txt`
and the compiled `FNIS_MMEExtensionsArousal_Behavior.hkx`. Pandora checks for
both the list and graph before registering the events. Nemesis can generate
its own graph, so working Nemesis output alone cannot verify this package.
Players rerun their usual generator after updating. They do not need the
modders tool.

## Regenerating the graph

1. In an isolated Skyrim SE Data folder, place the list and five loose clips
   in `meshes/actors/character/animations/MMEExtensionsArousal/`. Keep the
   list and clips together, with no gender subfolders.
2. Use FNIS Behavior SE 7.6 with both tool folders present. From
   `tools/GenerateFNIS_for_Modders/`, run `GenerateFNISforModders.exe` on the
   list. Check its log for five animations and copy the resulting
   `meshes/actors/character/behaviors/FNIS_MMEExtensionsArousal_Behavior.hkx`
   into this repository's `assets/animations/`. Regenerate after changing
   event names, clip paths or list bindings.
3. Build the package. The build runs the archive check automatically.
   To repeat it, run `python -B tools/verify_arousal_archive.py "dist/MME Extensions.zip"`.
   In a fresh Pandora run, check that both
   DefaultMale and DefaultFemale include the five paths and that 0_Master
   references the FNIS behavior. Keep generator output out of the release.

Accepted reactions hold the actor in place for three seconds and
never begin during combat, milking, a SexLab/OStim scene, mounted or seated
states, or another MME Extensions animation.
