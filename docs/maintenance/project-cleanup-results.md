# Desktop project cleanup results

The project measured **20.26 GiB and 130,169 files** at the end of verification. The [first inventory](project-cleanup-plan.md) measured **31.30 GiB and 1,731,475 files**. Both walks skipped the external xEdit Data junction. These figures count logical file lengths. Git history, verification records and inventory timing also affect the project total.

The cleanup removed **14.80 GiB** from the old working locations and retained **3.72 GiB** in nine verified local recovery archives. The net reduction across those batches was **11.07 GiB**. The local [recovery index](../../backups/cleanup-20261211/recovery-index.json) records original paths, file counts, byte counts and archive SHA-256 values. Each archive retains its project-relative paths.

| Area | Result |
| --- | --- |
| OStim compiler scratch | Removed 322 superseded generated trees. One extra import directory contained an ESP and went into recovery. Kept the last usable legacy imports and the latest compile and inspection evidence. Builds now reuse identical SDK inputs and clear successful compile and bytecode scratch. Failed runs keep their evidence. |
| Historical work | Archived 13 distinct dungeon overlays, desktop snapshots, blacksmith and xEdit work, the old scene compiler toolchain and Rust intermediates. Verified file names, lengths and CRCs against the originals, tested the archives and recorded their hashes. Both existing Git recovery bundles passed verification. |
| Build tools | Recovered the dialogue validator from ignored storage. All 12 .NET builders compiled into an isolated output location. Removed 58 generated files from Git. The previous builder outputs and the original validator directory, including its small master-list helper, are recoverable. |
| Loose scripts | The common and QuickStart options use the real quest script. Removed its duplicate placeholder source. Archived three disassemblies, the obsolete armor binary and the old loose milking diagnostic. All five historical ZIPs contained the backend-specific milking script only. |
| MCM | Removed three unreachable handlers for a retired slider. Kept its saved field and settings migration. The updated MCM compiled. Layout checks passed for 11 pages and 330 named controls. The quick-settings test now checks the dashboard and original settings share the same page. The layout suite checks row positions and collisions. |

## What the second pass caught

- The normal packager already checked OStim manifest hashes. The current checkout's integration entry was stale, and the pending controller change needed its own matching hashes. All 38 variants rebuilt from source. Their disassemblies matched the existing binaries after normalizing compiler labels, declaration order and debug annotations. The checkout now passes all source/PEX pairs and the 78-script effective-backend check. The controller manifest update accompanies the pending controller changes in the working tree.
- A clean compile exposed a missing RaceMenu function in the local SDK. Added the declaration after checking RaceMenu's signature. Both P+ scripts compiled, the three startup variants passed disassembly checks, and the deliberately compiled startup stub was rejected.
- Rebuilding the P+ feeding scene produced the shipped behavior and event list byte-for-byte. The registry writer emits its stage graph from an unordered map. After ordering those entries, every registry byte matched. Kept the pinned Scene Builder checkout and working CLI.
- The core plugin passed the vendor, patron dialogue, shout and maintenance builders in sequence. The final ESP matched the authored ESP byte-for-byte. The regenerated patron ESP also matched. Packaging now stages the generated records without copying them over those authored plugins. Both recovered dialogue checks passed on the core plugin and rejected the wrong plugin.
- Publication now builds the desktop DLL first, checks the DLL inside the candidate ZIP against that build and verifies the OStim file inventory, pairs and plugin hashes. A swapped PEX failed the regression. An incomplete candidate failed the real publication path, was removed and left the previous archive byte-identical. Windows PowerShell's replacement operation passed a separate fixture.

## Release status

The normal desktop package command stopped at the MSVC prerequisite. This machine lacks the Visual Studio x64 C++ toolchain with CMake and Ninja. The dungeon resource builder also confirmed that the original TNTR plugin and two Defeat poses are absent at the configured locations. Use `MME_VS_ROOT`, `MME_GAME_ROOT`, `MME_MO2_ROOT`, `MME_TNTR_ROOT` and `MME_DEFEAT_POSES` for nonstandard installations. The .NET checks here used the installed .NET 10 runtime with major-version roll-forward for the net9.0 builders.

The five historical player and QA archives passed CRC checks. Their original OStim manifest mismatches remain documented in the [audit](project-cleanup-plan.md). The latest QA archive passed installer-source, XML, startup, movement, trap-chance, vendor and patron checks. Its fullness animation files are under the optional Milk Fullness Idles installer choice.

A new full player ZIP, the native corpse-equip retest and an upgraded-save MCM check remain unverified. Skyrim and MO2 were not launched. VR stayed deferred. Reference assets, recovery bundles, the current native build evidence and the pending corpse-fix edits remain available.
