param(
    [switch]$VR
)

$ErrorActionPreference = "Stop"

# Builds the CommonLibSSE-NG lifecycle DLL used by the complete mod package.

# Use the Visual Studio installation that provides MSVC, CMake, and Ninja.
$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$devShell = & (Join-Path $projectRoot 'tools/Get-MSVCDevShell.ps1')
$vsRoot = Split-Path (Split-Path (Split-Path $devShell -Parent) -Parent) -Parent
$cmake = Join-Path $vsRoot "Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
$ninjaDir = Join-Path $vsRoot "Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja"

if (!(Test-Path -LiteralPath $devShell)) {
    throw "Visual Studio developer shell not found: $devShell"
}
if (!(Test-Path -LiteralPath $cmake)) {
    throw "CMake not found: $cmake"
}

if (!(Test-Path -LiteralPath (Join-Path $ninjaDir 'ninja.exe'))) { throw "Ninja not found in $ninjaDir" }
$python = & (Join-Path $projectRoot 'tools/Get-BuildInput.ps1') python
foreach ($generator in 'mcm_reference.py','generate_worm_references.py','generate_lore_editor_defaults.py','generate_narration_catalog.py') {
    & $python (Join-Path $projectRoot "tools/$generator")
    if ($LASTEXITCODE) { throw "Native source generation failed in $generator" }
}

# Import the x64 MSVC environment into this PowerShell process.
$environmentDump = cmd.exe /s /c "`"$devShell`" -arch=x64 -host_arch=x64 >nul && set"
if ($LASTEXITCODE -ne 0) { throw 'Could not initialize the x64 MSVC environment' }
foreach ($line in $environmentDump) {
    if ($line -match '^([^=]+)=(.*)$') {
        Set-Item -Path "Env:$($matches[1])" -Value $matches[2]
    }
}
$env:Path = "$ninjaDir;$env:Path"
$env:VCPKG_PLATFORM_TOOLSET = "v143"

Push-Location $projectRoot
try {
    $preset = if ($VR) { "vr-release-msvc" } else { "release-msvc" }
    $buildFolder = if ($VR) { "native-vr-release" } else { "native-release" }
    if (!$VR) {
        $desktop = Join-Path $projectRoot 'build/native-release'
        $cache = Join-Path $desktop 'CMakeCache.txt'
        if (Test-Path -LiteralPath $cache) {
            $homeEntry = Select-String -LiteralPath $cache -Pattern '^CMAKE_HOME_DIRECTORY:INTERNAL=(.*)$'
            if ($homeEntry -and [IO.Path]::GetFullPath($homeEntry.Matches[0].Groups[1].Value) -ne $projectRoot) {
                $directory = Get-Item -LiteralPath $desktop
                $buildRoot = (Resolve-Path -LiteralPath (Join-Path $projectRoot 'build')).Path
                if ($directory.Parent.FullName -ne $buildRoot -or $directory.Name -ne 'native-release' -or
                    ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Unexpected native build path $desktop" }
                $backup = Join-Path $buildRoot ("native-release-relocated-" + [guid]::NewGuid().ToString('N'))
                [IO.Directory]::Move($directory.FullName, $backup)
                Write-Host "Previous checkout's build retained at $backup"
            }
        }
    }
    & $cmake --preset $preset
    if ($LASTEXITCODE -ne 0) { throw "CMake configuration failed" }

    & $cmake --build --preset $preset
    if ($LASTEXITCODE -ne 0) { throw "Native plugin build failed" }

    $dll = Join-Path $projectRoot "build\$buildFolder\package\SKSE\Plugins\MMEExtensions.dll"
    if (!(Test-Path -LiteralPath $dll)) { throw "Build completed without producing $dll" }

    Write-Host ""
    Write-Host "Native plugin built successfully:" -ForegroundColor Green
    Write-Host $dll
    Write-Host "Run build-package.bat to create the complete mod archive."
} finally {
    Pop-Location
}
