# Run after the core native build and language packs. Never uses an installed test overlay.
param(
    [string]$OutputPath = (Join-Path $PSScriptRoot '../build/milk-magic/release'),
    [string]$GameRoot = (& (Join-Path $PSScriptRoot 'Get-BuildInput.ps1') game),
    [string]$MO2Root = (& (Join-Path $PSScriptRoot 'Get-BuildInput.ps1') mo2),
    [string]$Python = (& (Join-Path $PSScriptRoot 'Get-BuildInput.ps1') python),
    [string]$Assets = $(if ($env:MME_MAGIC_ASSETS) { $env:MME_MAGIC_ASSETS } else { "$HOME/Downloads/Milk Spell/TextureFix/MartialMilk_0_1_1" }),
    [ValidateRange(1,12)][int]$Jobs = 6
)
$ErrorActionPreference = 'Stop'
& $Python -B -X utf8 (Join-Path $PSScriptRoot 'spray-test/test_release.py')
if ($LASTEXITCODE) { throw 'Milk Magic staging safety checks failed' }
& $Python -B -X utf8 (Join-Path $PSScriptRoot 'spray-test/release.py') --output $OutputPath --game $GameRoot --mo2 $MO2Root --assets $Assets --jobs $Jobs
if ($LASTEXITCODE) { throw 'Milk Magic assembly or verification failed' }
