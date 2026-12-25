[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$JugsSource
)

$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $PSScriptRoot
$patchSource = Join-Path $projectRoot "fomod\choices\jugs-compatibility\Source\Scripts"

if (!(Test-Path -LiteralPath $JugsSource -PathType Container)) {
    throw "JUGS source folder not found: $JugsSource"
}

$sceneSources = @(Get-ChildItem -LiteralPath $JugsSource -File -Filter "*.psc" | Where-Object {
    (Get-Content -LiteralPath $_.FullName -Raw) -match 'SexLab\.StartSex\(sexActors, anims\)'
})

if (!$sceneSources.Count) {
    throw "No unpatched JUGS scenes found in $JugsSource"
}
if (!$PSCmdlet.ShouldProcess($patchSource, "Write $($sceneSources.Count) guarded JUGS scene fragments")) {
    return
}
New-Item -ItemType Directory -Force -Path $patchSource | Out-Null

foreach ($sourceFile in $sceneSources) {
    $scriptName = [IO.Path]::GetFileNameWithoutExtension($sourceFile.Name)
    $content = Get-Content -LiteralPath $sourceFile.FullName -Raw
    $guardedCall = "MMEJugsSafety.TryStart(SexLab, sexActors, anims, `"$scriptName`")"

    if ($content -match 'SexLab\.StartSex\(sexActors, anims\)\s*\r?\n\s*Jugs\.JugsSGOMilker\(([^\r\n]+)\)') {
        $arguments = $Matches[1]
        $replacement = "If $guardedCall`r`n    Jugs.JugsSGOMilker($arguments)`r`nEndIf"
        $content = [regex]::Replace($content, 'SexLab\.StartSex\(sexActors, anims\)\s*\r?\n\s*Jugs\.JugsSGOMilker\(([^\r\n]+)\)', $replacement, 1)
    } else {
        $content = $content -replace 'SexLab\.StartSex\(sexActors, anims\)', $guardedCall
    }

    Set-Content -LiteralPath (Join-Path $patchSource $sourceFile.Name) -Value $content -Encoding UTF8
}

Write-Host "Synchronized $($sceneSources.Count) guarded JUGS scene fragments."
