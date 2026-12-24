param(
    [string]$Assets = "$HOME/Downloads/Milk Spell/TextureFix/MartialMilk_0_1_1",
    [string]$Archive = "E:/Skyrim Modding/Skyrim Backup/Before Windows Reinstall/Vortex/downloads/skyrimse/XP32 Maximum Skeleton Special Extended-1988-5-06-1707663131.7z"
)
$ErrorActionPreference = 'Stop'
$root = Resolve-Path "$PSScriptRoot/../.."
$game = & "$root/tools/Get-BuildInput.ps1" game
$out = "$root/build/spray/MME Milk Spray Test"
New-Item -ItemType Directory -Force "$out/Scripts" | Out-Null
$imports = "$PSScriptRoot;$PSScriptRoot/sdk;$root/tools/mme-sdk;$game/Data/Scripts/Source;$game/Data/Source/Scripts"
foreach ($script in 'MMESprayControl','MMESprayTests','MMESprayHit') {
    & "$game/Papyrus Compiler/PapyrusCompiler.exe" "$script.psc" "-f=$game/Data/Source/Scripts/TESV_Papyrus_Flags.flg" "-i=$imports" "-o=$out/Scripts"
    if ($LASTEXITCODE) { throw "Could not compile $script" }
}
$folder = "Animations/Magic/Magic Nipple Animations - Ground"
& tar -xf $Archive -C "$root/build/spray" $folder
if ($LASTEXITCODE) { throw "Missing XPMSSE Ground animations" }
$Skeleton = "$root/build/spray/$folder"
& py "$PSScriptRoot/build.py" $Assets $Skeleton $out
if ($LASTEXITCODE) { throw 'Could not build test plugin' }

& py "$PSScriptRoot/verify.py" $out
if ($LASTEXITCODE) { throw "Test plugin verification failed" }
