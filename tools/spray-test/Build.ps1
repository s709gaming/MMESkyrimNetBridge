param(
    [string]$Assets = "$HOME/Downloads/Milk Spell/TextureFix/MartialMilk_0_1_1",
    [string]$Archive = "E:/Skyrim Modding/Skyrim Backup/Before Windows Reinstall/Vortex/downloads/skyrimse/XP32 Maximum Skeleton Special Extended-1988-5-06-1707663131.7z"
)
$ErrorActionPreference = 'Stop'
$root = Resolve-Path "$PSScriptRoot/../.."
$game = & "$root/tools/Get-BuildInput.ps1" game
$out = "$root/build/spray/MME Milk Spray Test"
New-Item -ItemType Directory -Force "$out/Scripts" | Out-Null
$gen = "$root/build/spray/source"
New-Item -ItemType Directory -Force $gen | Out-Null
& py "$PSScriptRoot/page.py" $gen
if ($LASTEXITCODE) { throw "Page generation failed" }
$all = "$gen;$root/Source/Scripts;$root/tools/skyui-sdk;$root/tools/mme-sdk;$root/tools/ostim-sdk;$root/tools/omania-sdk;$root/tools/arousal-sdk;$root/tools/skyrimnet-sdk;$game/Data/Scripts/Source;$game/Data/Source/Scripts"
$imports = "$PSScriptRoot;$all;$PSScriptRoot/sdk"
foreach ($script in 'MMEAlertsMCM','MMEAlertsController','MMEAlertsSkyrimNet','MMEExtensionsNative','MMESprayWardrobe','MMESpraySettings','MMESprayControl','MMESprayTests','MMESprayHit') {
    $paths = if ($script -like "MMEAlerts*") { $all } else { $imports }
    & "$game/Papyrus Compiler/PapyrusCompiler.exe" "$script.psc" "-f=$game/Data/Source/Scripts/TESV_Papyrus_Flags.flg" "-i=$paths" "-o=$out/Scripts"
    if ($LASTEXITCODE) { throw "Could not compile $script" }
}
$folder = "Animations/Magic/Magic Nipple Animations - Ground"
& tar -xf $Archive -C "$root/build/spray" $folder
if ($LASTEXITCODE) { throw "Missing XPMSSE Ground animations" }
$Skeleton = "$root/build/spray/$folder"
& py "$PSScriptRoot/build.py" $Assets $Skeleton $out
if ($LASTEXITCODE) { throw 'Could not build test plugin' }

# The prototype needs the matching native placement helper.
$dll = "$root/build/native-release/package/SKSE/Plugins/MMEExtensions.dll"
if (!(Test-Path $dll)) { throw "Build the native plugin before Milk Spray." }
Copy-Item -LiteralPath $dll -Destination "$out/SKSE/Plugins/" -Force
& py "$PSScriptRoot/verify.py" $out
if ($LASTEXITCODE) { throw "Test plugin verification failed" }
