$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$devShell = & (Join-Path $PSScriptRoot 'Get-MSVCDevShell.ps1')
$out = Join-Path $root 'build/tool-bridge/tests'
$include = Join-Path $root 'build/native-release/vcpkg_installed/x64-windows-static-md/include'
New-Item -ItemType Directory -Force $out | Out-Null
Push-Location $out
try {
    & cmd.exe /d /s /c "`"$devShell`" -arch=x64 -host_arch=x64 >nul && cl.exe /nologo /std:c++latest /utf-8 /EHsc /W4 /WX /external:W0 /external:I`"$include`" `"$root/tools/test_tool_bridge.cpp`" `"$root/src/ToolBridge.cpp`" `"$root/src/Diagnostics.cpp`" /Fe:test.exe"
    if ($LASTEXITCODE) { throw 'Tool bridge test compilation failed' }
    & ./test.exe
    if ($LASTEXITCODE) { throw 'Tool bridge tests failed' }
} finally { Pop-Location }
