param([switch]$MilkMagic, [string]$StageDir)
$ErrorActionPreference = 'Stop'
$root=(Resolve-Path "$PSScriptRoot/../..").Path
$game=& "$root/tools/Get-BuildInput.ps1" game
$python=& "$root/tools/Get-BuildInput.ps1" python
$work=Join-Path $root ('build/hud/' + [guid]::NewGuid().ToString('N'))
$out="$work/MME Extensions - Player Milk Bar QA"
$source="$out/Source/Scripts"
$gen="$work/gen"
New-Item -ItemType Directory -Force "$out/Scripts","$out/Interface/exported/widgets/mmeextensions",$gen | Out-Null
Write-Host "Stage: $out"
$menu="$root/Source/Scripts"
if ($MilkMagic) {
    & $python "$root/tools/spray-test/page.py" $gen
    if ($LASTEXITCODE) { throw 'Magic generation failed' }
    $menu=$gen
}
& $python "$PSScriptRoot/prepare.py" $source $menu
if ($LASTEXITCODE) { throw 'Source preparation failed' }
$imports="$source;$gen;$root/Source/Scripts;$PSScriptRoot/sdk;$root/tools/skyui-sdk;$root/tools/mme-sdk;$root/tools/ostim-sdk;$root/tools/omania-sdk;$root/tools/arousal-sdk;$root/tools/skyrimnet-sdk;$game/Data/Scripts/Source;$game/Data/Source/Scripts;$root/tools/spray-test;$root/tools/spray-test/sdk"
foreach ($script in Get-ChildItem $source -Filter '*.psc') {
    & "$game/Papyrus Compiler/PapyrusCompiler.exe" $script.Name "-f=$game/Data/Source/Scripts/TESV_Papyrus_Flags.flg" "-i=$imports" "-o=$out/Scripts"
    if ($LASTEXITCODE -or !(Test-Path "$out/Scripts/$($script.BaseName).pex")) {throw "Compilation failed for $script"}
}
& dotnet build "$PSScriptRoot/Hud.csproj" -p:NuGetAudit=false --ignore-failed-sources -v:q
if ($LASTEXITCODE) { throw 'Quest builder failed' }
& dotnet "$PSScriptRoot/bin/Debug/net10.0/Hud.dll" "$root/MMEAlert.esp" "$out/MME Extensions - Player Milk Bar.esp"
if ($LASTEXITCODE) {throw 'Quest validation failed'}
& $python "$PSScriptRoot/widget.py" "$out/Interface/exported/widgets/mmeextensions/PlayerMilkBar.swf"
if ($LASTEXITCODE) {throw 'Widget build failed'}
& $python "$PSScriptRoot/normalize_labels.py" "$out/Scripts/MMEAlertsMCM.pex"
if ($LASTEXITCODE) { throw 'Label validation failed' }
Compress-Archive -Path "$out/*" -DestinationPath "$out.zip"
& $python "$PSScriptRoot/verify.py" "$out.zip"
if ($LASTEXITCODE) { throw 'Package validation failed' }
Write-Host "Package: $out.zip"
if ($StageDir) {
    # Both menus hide the HUD settings until the optional quest is installed.
    $menuRoot = $StageDir
    if ($MilkMagic) {
        $menuRoot = Join-Path $StageDir 'fomod/choices/milk-magic/core'
    } else {
        $hud = Join-Path $StageDir 'fomod/choices/player-milk-bar'
        $menuRoot = $hud
        New-Item -ItemType Directory -Force "$hud/Source/Scripts", "$hud/Scripts" | Out-Null
        Copy-Item -LiteralPath "$out/MME Extensions - Player Milk Bar.esp" -Destination $hud
        Copy-Item -LiteralPath "$out/Interface" -Destination $hud -Recurse
        # The optional runner adds the four meter checks to the base suites.
        foreach ($name in 'MMEPlayerMilkBar','MMEPlayerMilkBarMath','MMEPlayerMilkBarTests','MMERegressionTests') {
            Copy-Item -LiteralPath "$out/Scripts/$name.pex" -Destination "$hud/Scripts"
            Copy-Item -LiteralPath "$source/$name.psc" -Destination "$hud/Source/Scripts"
        }
    }
    Copy-Item -LiteralPath "$out/Scripts/MMEAlertsMCM.pex" -Destination "$menuRoot/Scripts" -Force
    if (Test-Path "$menuRoot/Source/Scripts") {
        Copy-Item -LiteralPath "$source/MMEAlertsMCM.psc" -Destination "$menuRoot/Source/Scripts" -Force
    }
}
