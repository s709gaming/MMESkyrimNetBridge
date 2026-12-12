$devShell = & (Join-Path $PSScriptRoot 'Get-MSVCDevShell.ps1')
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'build/diagnostics/feeding-evidence-tests'
New-Item -ItemType Directory -Force $out | Out-Null
$include=Join-Path $root 'build/native-release/vcpkg_installed/x64-windows-static-md/include'
Push-Location $out
try {
 & cmd.exe /d /s /c "`"$devShell`" -arch=x64 -host_arch=x64 >nul && cl.exe /nologo /std:c++20 /utf-8 /EHsc /I`"$include`" /I`"$root/include`" `"$root/tools/test_feeding_evidence.cpp`" /Fe:test.exe"
 if($LASTEXITCODE){throw 'Feeding evidence test compile failed'}
 & ./test.exe (Join-Path $root "fomod/choices/breastfeeding-scenes/meshes/actors/character/behaviors/FNIS_MMEFeeding_Behavior.hkx")
 if($LASTEXITCODE){throw 'Feeding evidence tests failed'}
} finally {Pop-Location}
