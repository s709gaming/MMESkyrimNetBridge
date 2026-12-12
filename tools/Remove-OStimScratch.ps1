param([Parameter(Mandatory)][string]$Path)
$ErrorActionPreference = 'Stop'
$directory = Get-Item -LiteralPath $Path
$parent = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../build/diagnostics')).Path
if ($directory.Parent.FullName -ne $parent -or $directory.Name -notmatch '^ostim-(compiled|only-bytecode)-[a-f0-9]{32}$' -or
    ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw "Unexpected OStim scratch directory $Path"
}
$files = @(Get-ChildItem -LiteralPath $directory.FullName -Force)
foreach ($file in $files) {
    if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.Extension -notin '.pex','.pas') {
        throw "Unexpected file in OStim scratch directory $($file.Name)"
    }
}
foreach ($file in $files) { Remove-Item -LiteralPath $file.FullName -Force }
[IO.Directory]::Delete($directory.FullName)
