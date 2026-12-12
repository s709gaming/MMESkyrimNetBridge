$ErrorActionPreference = 'Stop'
$cache = Join-Path (Split-Path -Parent $PSScriptRoot) 'build/diagnostics'
$pointer = Join-Path $cache 'current-ostim-imports.txt'
if (Test-Path -LiteralPath $pointer) {
    $name = (Get-Content -LiteralPath $pointer -Raw).Trim()
    if ($name -notmatch '^ostim-only-imports-[a-f0-9]{64}$') { throw 'Invalid isolated import cache pointer' }
    $path = Join-Path $cache $name
} else {
    # Older builds have no pointer to their last prepared SDK.
    $path = (Get-ChildItem -LiteralPath $cache -Directory -Filter 'ostim-only-imports-*' |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'Actor.psc') } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if (!$path -or !(Test-Path -LiteralPath (Join-Path $path 'Actor.psc'))) { throw 'Build the isolated OStim backend first' }
return $path
