$devShell = & (Join-Path $PSScriptRoot 'Get-MSVCDevShell.ps1')
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'build/diagnostics/patron-reservations'
New-Item -ItemType Directory -Force $out | Out-Null
Push-Location $out
try {
 & cmd.exe /d /s /c "`"$devShell`" -arch=x64 -host_arch=x64 >nul && cl.exe /nologo /std:c++20 /utf-8 /EHsc /W4 /WX `"$root/tools/test_patron_reservations.cpp`" /Fe:test.exe"
 if($LASTEXITCODE){throw 'Patron reservation test compile failed'}
 & ./test.exe
 if($LASTEXITCODE){throw 'Patron reservation tests failed'}
} finally {Pop-Location}
