$ErrorActionPreference = 'Stop'
$devShell = & (Join-Path $PSScriptRoot 'Get-MSVCDevShell.ps1')
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'build/diagnostics/armor-events'
New-Item -ItemType Directory -Force $out | Out-Null
Push-Location $out
try {
    & cmd.exe /d /s /c "`"$devShell`" -arch=x64 -host_arch=x64 >nul && cl.exe /nologo /std:c++20 /utf-8 /EHsc /W4 /WX `"$root/tools/test_armor_events.cpp`" /Fe:test.exe"
    if ($LASTEXITCODE) { throw 'Armor event test compile failed' }
    & ./test.exe
    if ($LASTEXITCODE) { throw 'Armor event test failed' }
} finally { Pop-Location }

$source = Get-Content -Raw -LiteralPath "$root/src/Plugin.cpp"
$effects = ($source -split 'void SendMMEEffectEvent\(')[1] -split 'std::uint64_t ActiveEffectKey' | Select-Object -First 1
$main = Get-Content -Raw -LiteralPath "$root/Source/Scripts/MMEAlertsController.psc"
if ($effects -notmatch '(?s)kMMEEffectEvent.*?kMMEEffectRemovedEvent.*?source->SendEvent.*?gCreationEffects.Matches.*?kCreationApplied.*?kCreationRemoved.*?source->SendEvent.*?gMasterTraceEnabled' -or
    $source -notmatch '(?s)kPreLoadGame\) gCreationEffects.PrepareLoad\(\);\s+else gCreationEffects.Select\(0, 0\)' -or
    $main -notmatch '(?s)Function UnregisterCreationEffects\(\).*?MMEExtensions_MMEEffectApplied.*?MMEExtensions_MMEEffectRemoved.*?MMEExtensions_CreationApplied.*?MMEExtensions_CreationRemoved' -or
    $main -notmatch '(?s)Function RegisterCreationEffects\(\).*?SelectCreationEffects.*?UnregisterCreationEffects\(\).*?If filtered.*?MMEExtensions_CreationApplied.*?MMEExtensions_CreationRemoved.*?Else.*?MMEExtensions_MMEEffectApplied.*?MMEExtensions_MMEEffectRemoved' -or
    $main -notmatch '(?s)Event OnNativeLifecycle\(.*?If reason == "load".*?RegisterCreationEffects\(\)' -or
    $main -notmatch 'GetFormFromFile\(localEffectID, "MilkModNEW.esp"\)') {
    throw 'Preserve the legacy events, restore filtered creation subscriptions on load and resolve high form IDs safely'
}
$dispatch = ($source -split 'void SendArmorEvent\(')[1] -split 'class LifecycleEventSink' | Select-Object -First 1
if ($source -notmatch '(?s)bool IsDeadOrDying.*?actor->IsDead\(\).*?kDying' -or
    $source -notmatch '(?s)GetNearbyActors\(.*?result.push_back\(player\).*?IsDeadOrDying\(actor\).*?kContinue.*?result.push_back\(actor\)' -or
    $dispatch -notmatch '(?s)if \(!gArmorEvents.Allow\([^\n]*IsDeadOrDying\(actor\).*?return;.*?source->SendEvent' -or
    $source -notmatch '(?s)kPreLoadGame.*?kNewGame.*?gArmorEvents.Reset\(\)') {
    throw 'Armor events must be filtered before dispatch and reset for a different save'
}
$registry = Get-Content -Raw -LiteralPath "$root/src/DwemerAttachmentRegistry.cpp"
if ($source -notmatch '(?s)kDataLoaded.*?InitializeCreatureArmor\(\).*?LifecycleEventSink::GetSingleton\(\)->Register' -or
    $source -notmatch 'keyword\(0x68F5, "CFArmorNormal"\)' -or
    $source -notmatch 'keyword\(0x68F6, "CFArmorAroused"\)' -or
    $dispatch -notmatch '(?s)if \(MME::IsCreatureSkin.*?gMasterTraceEnabled.load.*?return;.*?gArmorEvents.Allow' -or
    $registry -notmatch '(?s)views.erase\(id\);\s*if\(!MME::IsCreatureSkin\(id,armor\)\) Refresh\(id\)' -or
    $registry -notmatch '(?s)views.erase\(e->newContainer\);.*?IsCreatureSkin\(e->oldContainer,armor\).*?IsCreatureSkin\(e->newContainer,armor\).*?records.erase') {
    throw 'Filter creature skins before dispatch and inspection, preserving attachment cleanup'
}
foreach ($folder in 'Source/Scripts', 'fomod/choices/ostim-only/Source/Scripts') {
    $controller = Get-Content -Raw -LiteralPath "$root/$folder/MMEAlertsController.psc"
    $equip = (($controller -split 'Event OnArmorEquipped\(')[1] -split 'EndEvent')[0]
    if ($equip -notmatch '(?s)If wearer == None \|\| wearer.IsDead\(\)\s+Return\s+EndIf\s+If !IsExtensionsEnabled\(\).*?MMEActorPromptState.Refresh') {
        throw "Missing early guard for delayed equip events in $folder"
    }
    $remove = (($controller -split 'Event OnArmorUnequipped\(')[1] -split 'EndEvent')[0]
    if ($remove -notmatch '(?s)If !wearer.IsDead\(\)\s+MMEActorPromptState.Refresh\(wearer\)\s+EndIf.*?MMETimedArmorLock.HandleUnequip.*?HandleCustomArmorUnequipped') {
        throw "Missing armor cleanup in $folder"
    }
}
$locks = Get-Content -Raw -LiteralPath "$root/Source/Scripts/MMETimedArmorLock.psc"
if ($locks -notmatch '(?s)Bool Function HandleUnequip.*?If target.IsDead\(\)\s+ClearState\(target\)\s+RefreshScheduling\(\)\s+Return False.*?target.EquipItem') {
    throw 'A timed lock must not restore removed armor to a corpse'
}
Write-Host 'PASS: creature skin filtering, armor dispatch, concurrent swaps, resurrection, cleanup and save reset'
