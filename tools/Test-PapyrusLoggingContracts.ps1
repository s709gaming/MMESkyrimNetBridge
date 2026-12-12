. (Join-Path $PSScriptRoot 'LocalizationContract.ps1')
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$mcm = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMEAlertsMCM.psc") -Raw | Remove-MMELocalizationWrappers
$log = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMELog.psc") -Raw | Remove-MMELocalizationWrappers
$debug = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMEDebug.psc") -Raw | Remove-MMELocalizationWrappers
$dialogue = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMENPCDialog.psc") -Raw | Remove-MMELocalizationWrappers
$diagnostics = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMEDiagnostics.psc") -Raw | Remove-MMELocalizationWrappers

if ($mcm -notmatch 'AddToggleOption\("Papyrus Logging"' -or $mcm -match 'Verbose Papyrus Logging') {
    throw "The Troubleshoot MCM does not expose a single logging switch"
}
foreach ($removedLabel in @('Specific Diagnostic Traces', 'Papyrus Audit Trace', 'Vendor Animation', 'Milk Dialogue Timing')) {
    $legacyCall = 'AddToggleOption("' + $removedLabel + '"'
    if ($mcm -match [regex]::Escape($legacyCall)) { throw "Legacy public logging toggle remains: $removedLabel" }
}
if (($mcm + $log) -match 'enableVerbosePapyrusLogging' -or $log -notmatch 'GetIntValue\(GetSettingsFile\(\), "enablePapyrusTrace", 0\) == 1') {
    throw "Only the master setting should enable logging"
}
if ($log -notmatch 'If IsDiagnosticEnabled\(\)\s+Debug.Trace' -or $log -notmatch 'Function MasterDiagnostic\([^\n]+\s+Diagnostic\(reportText, severity\)') {
    throw "Both diagnostic paths must use the single logging switch"
}
if ($debug -notmatch 'Bool Function IsVendorAnimationTraceEnabled\(\)[\s\S]*?MMELog\.IsDiagnosticEnabled\(\)' -or $dialogue -notmatch 'Bool Function IsDialogueTimingTraceEnabled\(\) Global[\s\S]*?MMELog\.IsDiagnosticEnabled\(\)') {
    throw "Vendor or milk-dialogue detail did not move to Papyrus Logging"
}
if ($diagnostics -match 'enableDiagnosticPapyrusTrace') {
    throw "Manual audit logging still reads the retired public trace setting"
}
Write-Host "Papyrus logging contracts passed." -ForegroundColor Green
