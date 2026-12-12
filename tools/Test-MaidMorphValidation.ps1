$ErrorActionPreference = 'Stop'
$devShell = & (Join-Path $PSScriptRoot 'Get-MSVCDevShell.ps1')
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'build/diagnostics/maid-morph-validation'
New-Item -ItemType Directory -Force $out | Out-Null
Push-Location $out
try {
    & cmd.exe /d /s /c "`"$devShell`" -arch=x64 -host_arch=x64 >nul && cl.exe /nologo /std:c++20 /utf-8 /EHsc /W4 /WX `"$root/tools/test_maid_morph_validation.cpp`" /Fe:test.exe"
    if ($LASTEXITCODE) { throw 'Maid morph test compile failed' }
    & ./test.exe
    if ($LASTEXITCODE) { throw 'Maid morph test failed' }
} finally { Pop-Location }
