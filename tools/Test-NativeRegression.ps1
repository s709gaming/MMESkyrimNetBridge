$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$devShell = & (Join-Path $PSScriptRoot 'Get-MSVCDevShell.ps1')
$out = Join-Path $root 'build/diagnostics/native-regression'
$include = Join-Path $root 'build/native-release/vcpkg_installed/x64-windows-static-md/include'
$tests = @(
    'test_native_regression.cpp'
    'test_milk_combat.cpp'
    'test_milk_spell_power.cpp'
    'spray-test/player_casting.cpp'
    'test_milk_cover.cpp'
    'test_npc_spray.cpp'
    'test_volley_flight.cpp'
)
New-Item -ItemType Directory -Force $out | Out-Null
Push-Location $out
try {
    # Each fixture has its own main. Initialize the MSVC shell once for the suite.
    $commands = foreach ($file in $tests) {
        $name = [IO.Path]::GetFileNameWithoutExtension($file)
        # The casting fixture exercises game events with standard C++ assertions.
        $mode = if ($name -eq 'player_casting') { '/UNDEBUG' } else { '/DNDEBUG' }
        "cl.exe /nologo /std:c++latest /utf-8 /EHsc $mode /W4 /WX /external:W0 /external:I`"$include`" `"$PSScriptRoot/$file`" /Fe:$name.exe"
    }
    & cmd.exe /d /s /c "`"$devShell`" -arch=x64 -host_arch=x64 >nul && $($commands -join ' && ')"
    if ($LASTEXITCODE) { throw 'Native regression compilation failed' }
    foreach ($file in $tests) {
        $exe = [IO.Path]::GetFileNameWithoutExtension($file) + '.exe'
        & (Join-Path $out $exe)
        if ($LASTEXITCODE) { throw "$file failed" }
    }
} finally { Pop-Location }
