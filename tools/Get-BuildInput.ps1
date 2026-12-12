param([Parameter(Mandatory)][ValidateSet('game','mo2','assembler','python')][string]$Name)
$ErrorActionPreference = 'Stop'
$python = (Get-Command python -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (!$python -or $python -like '*\Microsoft\WindowsApps\python.exe') {
    $python = & py -3 -c 'import sys; print(sys.executable)'
    if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $python -PathType Leaf)) { throw 'Install Python 3 to run the build tools.' }
    $env:Path = "$(Split-Path -Parent $python);$env:Path"
}
if ($Name -eq 'python') { return $python }
$path = & $python -B (Join-Path $PSScriptRoot 'build_paths.py') $Name
if ($LASTEXITCODE -ne 0 -or !$path) { throw "Could not resolve $Name build input." }
return $path
