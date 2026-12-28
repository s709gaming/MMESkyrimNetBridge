. (Join-Path $PSScriptRoot 'LocalizationContract.ps1')
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$mcm = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMEAlertsMCM.psc") -Raw | Remove-MMELocalizationWrappers
$log = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMELog.psc") -Raw | Remove-MMELocalizationWrappers
$debug = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMEDebug.psc") -Raw | Remove-MMELocalizationWrappers
$dialogue = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMENPCDialog.psc") -Raw | Remove-MMELocalizationWrappers
$diagnostics = Get-Content -LiteralPath (Join-Path $projectRoot "Source\Scripts\MMEDiagnostics.psc") -Raw | Remove-MMELocalizationWrappers

if ([regex]::Matches($mcm, 'AddToggleOption\("Diagnostic Logging"').Count -ne 1 -or
    $mcm -match 'AddToggleOption\("(Verbose )?Papyrus Logging"') {
    throw "The Troubleshoot MCM does not expose a single logging switch"
}
foreach ($removedLabel in @('Specific Diagnostic Traces', 'Papyrus Audit Trace', 'Vendor Animation', 'Milk Dialogue Timing')) {
    $legacyCall = 'AddToggleOption("' + $removedLabel + '"'
    if ($mcm -match [regex]::Escape($legacyCall)) { throw "Legacy public logging toggle remains: $removedLabel" }
}
$controller = Get-Content -LiteralPath (Join-Path $projectRoot 'Source\Scripts\MMEAlertsController.psc') -Raw
$settings = Get-Content -LiteralPath (Join-Path $projectRoot 'Source\Scripts\MMEMCMSettings.psc') -Raw
if (($mcm + $log) -match 'enableVerbosePapyrusLogging' -or
    $settings -notmatch 'field = "enablePapyrusTrace"' -or
    $settings -notmatch 'ReportMasterLoggingState\(' -or
    $log -notmatch 'Return HasDiagnostics\(\) && MMEExtensionsNative\.DiagnosticsEnabled\(\)') {
    throw "MCM, MCP and Papyrus must share the saved switch and live native gate"
}
if ($log -notmatch 'If IsDiagnosticEnabled\(\)\s+MMEExtensionsNative\.WriteDiagnostic\(reportText, severity, False\)' -or
    $log -notmatch 'Function MasterDiagnostic\([^\n]+\s+Diagnostic\(reportText, severity\)' -or
    $log -notmatch 'Function Status\([^\n]+\s+Diagnostic\(reportText, severity\)') {
    throw "Routine and status messages must use the shared writer only when enabled"
}
if ([regex]::Matches($log, 'Debug\.Trace\(').Count -ne 1 -or
    $log -notmatch 'Function Alarm\([^\n]+\s+If HasDiagnostics\(\) && MMEExtensionsNative\.WriteDiagnostic\(reportText, severity, True\)\s+Return\s+EndIf\s+(;[^\n]+\s+)?Debug\.Trace\(reportText, severity\)') {
    throw "Only a failed alarm write may fall back to the engine log"
}
if ($controller -match '(?m)^\s*RegisterForModEvent\("MMEExtensions_(MovementAudio(Trace|Alarm)|MaidBodyTrace)"' -or
    $controller -match 'MMEExtensionsNative\.ReportBossChestLoggingSetting\(' -or
    $controller -notmatch 'RegisterForModEvent\("MMEExtensions_MaidBodyComplete"') {
    throw "Keep body completion registered and avoid duplicate native traces"
}
$inputs = @(
    (Join-Path $projectRoot 'Source\Scripts')
    (Join-Path $projectRoot 'Source\MMECompatibilityOverrides')
    (Join-Path $projectRoot 'tools\spray-test')
    (Join-Path $projectRoot 'tools\player-milk-bar')
    (Join-Path $projectRoot 'fomod\choices\maid-roster-ui\Source\Scripts')
)
$files = Get-ChildItem -LiteralPath $inputs -File | Where-Object {
    $_.Name -ne 'MMELog.psc' -and ($_.Extension -in '.psc','.inc' -or $_.Name -in 'prepare.py','page.py')
}
$direct = $files | Select-String -Pattern '^\s*Debug\.Trace\s*\(' | Select-Object -First 1
if ($direct) { throw "Route diagnostics through MMELog in $($direct.Path) line $($direct.LineNumber)" }
if ($debug -notmatch 'Bool Function IsVendorAnimationTraceEnabled\(\)[\s\S]*?MMELog\.IsDiagnosticEnabled\(\)' -or $dialogue -notmatch 'Bool Function IsDialogueTimingTraceEnabled\(\) Global[\s\S]*?MMELog\.IsDiagnosticEnabled\(\)') {
    throw "Vendor or milk-dialogue detail must use Diagnostic Logging"
}
if ($diagnostics -match 'enableDiagnosticPapyrusTrace') {
    throw "Manual audit logging still reads the retired public trace setting"
}
Write-Host "Papyrus logging contracts passed." -ForegroundColor Green
