$ErrorActionPreference = 'Stop'
$devShell = & (Join-Path $PSScriptRoot 'Get-MSVCDevShell.ps1')
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'build/diagnostics/smart-narration'
New-Item -ItemType Directory -Force $out | Out-Null
Push-Location $out
try {
    & cmd.exe /d /s /c "`"$devShell`" -arch=x64 -host_arch=x64 >nul && cl.exe /nologo /std:c++20 /utf-8 /EHsc /W4 /WX `"$root/tools/test_smart_narration.cpp`" /Fe:test.exe"
    if ($LASTEXITCODE) { throw 'Smart Narration test compile failed' }
    & ./test.exe
    if ($LASTEXITCODE) { throw 'Smart Narration test failed' }
} finally { Pop-Location }

& python -B (Join-Path $PSScriptRoot 'test_smart_narration.py')
if ($LASTEXITCODE) { throw 'Smart Narration routing checks failed' }
Write-Host 'PASS Smart Narration priority, cooldown, save reset and actor isolation'
