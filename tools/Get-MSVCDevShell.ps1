$ErrorActionPreference = 'Stop'
$candidates = @()
if ($env:MME_VS_ROOT) {
    $candidates += $env:MME_VS_ROOT
} else {
    $locator = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
    if (Test-Path -LiteralPath $locator) {
        $candidates += & $locator -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    }
    $candidates += 'E:/Visual Studio'
}
foreach ($candidate in $candidates) {
    $shell = Join-Path $candidate 'Common7/Tools/VsDevCmd.bat'
    if (Test-Path -LiteralPath $shell) { return (Resolve-Path -LiteralPath $shell).Path }
}
throw 'MSVC x64 build tools are required. Set MME_VS_ROOT to a Visual Studio installation with C++ tools, CMake and Ninja.'
