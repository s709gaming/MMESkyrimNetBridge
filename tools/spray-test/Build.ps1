param(
    [string]$Assets = "$HOME/Downloads/Milk Spell/TextureFix/MartialMilk_0_1_1"
)
$ErrorActionPreference = 'Stop'
$root = Resolve-Path "$PSScriptRoot/../.."
$game = & "$root/tools/Get-BuildInput.ps1" game
$mo2 = & "$root/tools/Get-BuildInput.ps1" mo2
$python = & "$root/tools/Get-BuildInput.ps1" python
$motion = "$mo2/mods"
$out = "$root/build/spray/MME Milk Spray Test"
New-Item -ItemType Directory -Force "$out/Scripts" | Out-Null
$gen = "$root/build/spray/source"
New-Item -ItemType Directory -Force $gen | Out-Null
& $python "$PSScriptRoot/page.py" $gen
if ($LASTEXITCODE) { throw "Page generation failed" }
$all = "$gen;$root/Source/Scripts;$root/tools/skyui-sdk;$root/tools/mme-sdk;$root/tools/ostim-sdk;$root/tools/omania-sdk;$root/tools/arousal-sdk;$root/tools/skyrimnet-sdk;$game/Data/Scripts/Source;$game/Data/Source/Scripts"
$imports = "$PSScriptRoot;$all;$PSScriptRoot/sdk"
foreach ($script in 'MMEAlertsMCM','MMEAlertsController','MMEAlertsSkyrimNet','MMEPatronOptions','MMEExtensionsNative','MMENarrationDefaults','MMEChestCurseNarration','MMEMageAliases','MMESprayWardrobe','MMESpraySettings','MMESprayControl','MMESprayReserve','MMESprayNotices','MMESprayTests','MMESprayHit','MMEMilkLanceHit','MMESprayRoster','MMESprayAssist','MMESprayLab','MMEMaidRosterUI') {
    $paths = if ($script -like "MMEAlerts*" -or $script -eq "MMEChestCurseNarration") { "$all;$PSScriptRoot;$PSScriptRoot/sdk" } elseif ($script -eq "MMEMaidRosterUI") { "$gen;$root/tools/magelight-sdk;$root/fomod/choices/maid-roster-ui/Source/Scripts;$imports" } else { $imports }
    & "$game/Papyrus Compiler/PapyrusCompiler.exe" "$script.psc" "-f=$game/Data/Source/Scripts/TESV_Papyrus_Flags.flg" "-i=$paths" "-o=$out/Scripts"
    if ($LASTEXITCODE) { throw "Could not compile $script" }
}
& $python "$PSScriptRoot/build.py" $Assets $out $motion "$game/Data/Skyrim.esm"
if ($LASTEXITCODE) { throw 'Could not build test plugin' }

# Include the same templates used to generate the compiled fallback.
$data = "SKSE/Plugins/StorageUtilData/MMEAlerts"
New-Item -ItemType Directory -Force "$out/$data/Narration" | Out-Null
foreach ($name in 'DwemerArmor','TentacleArmor','MilkDrinking','MilkMaidCreation','Thoughts','MilkCravings','ShoutBreastfeeding') {
    Copy-Item -LiteralPath "$root/$data/Narration/$name.json" -Destination "$out/$data/Narration" -Force
}
foreach ($name in 'DungeonTraps','TentacleEffectNarration','DwemerEffectNarration','DwemerSuitNarration','DwemerAttachmentNarration') {
    Copy-Item -LiteralPath "$root/$data/$name.json" -Destination "$out/$data" -Force
}

# The prototype needs the matching native placement helper.
$dll = "$root/build/native-release/package/SKSE/Plugins/MMEExtensions.dll"
if (!(Test-Path $dll)) { throw "Build the native plugin before Milk Spray." }
Copy-Item -LiteralPath $dll -Destination "$out/SKSE/Plugins/" -Force
& $python "$PSScriptRoot/verify.py" $out $motion
if ($LASTEXITCODE) { throw "Test plugin verification failed" }
