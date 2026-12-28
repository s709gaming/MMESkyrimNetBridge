"""Protect the original MCM boundary and quick-settings integration contracts."""
from localization_contract import unlocalize, papyrus_code
from pathlib import Path
import hashlib
import re

ROOT = Path(__file__).resolve().parents[1]
original = unlocalize((ROOT / 'Source/MMECompatibilityOverrides/MilkMCM.psc').read_text())
# Protect the whole menu, including the item and difficulty helpers.
restored = papyrus_code(original)
assert 'roster[MaidIndex] != selected' in restored
assert 'MaidIndex >= MaidlistA.Length' in restored
assert 'baseRate + MaidMilkGen' in restored
assert restored.count('MMECoreFixes.Rate(') == 2
regions = re.findall(r'MilkEco(\w+) .*?CalculateServiceTaxHelper\(MilkQ.MilkE.MilkEco(\w+)', original)
assert len(regions) == 10 and all(place == rate for place, rate in regions)
assert hashlib.sha256(restored.encode()).hexdigest() == '2ecc2ec78bd1001293923fa6bd9320d832108c01a9ae5386d73ddb7fc72a0d72', 'Original MCM changed beyond the reviewed selection, preview, sync and item-fitting fixes'

facade = unlocalize((ROOT / 'Source/Scripts/MMEOriginalSettings.psc').read_text())
mcm = unlocalize((ROOT / 'Source/Scripts/MMEAlertsMCM.psc').read_text())
states = set(re.findall(r'Add\w+OptionST\("(OG\w+)"', facade))
assert len(states) == 14
defaults = (ROOT / 'Source/Scripts/MMEAlertsFlatRateDefaults.psc').read_text()
assert 'TimesMilkedMult' not in papyrus_code(defaults), 'Setup must preserve the original leveling multiplier'
general = facade.split('Function DrawGeneralColumns(', 1)[1].split('EndFunction', 1)[0]
assert re.findall(r'Add\w+OptionST\("(OG\w+)"', general)[0] == 'OGLeveling'
assert '"Milk Maid Leveling Speed"' in general
assert 'milk.TimesMilkedMult = multipliers[index]' in facade
for state in states:
    assert re.search(r'(?m)^State ' + state + r'\s*$', mcm), state
assert 'JsonUtil.Set' not in facade, 'MME values must not acquire a second authority'
assert not re.search(r'(?i)RegisterFor.*Update|Utility.Wait|AssignSlot|SetMilkCurrent', re.sub(r';[^\n]*', '', facade)), 'Quick settings must not poll, convert actors or replace milk calculations'
assert 'While index < maids.Length' in facade and 'Actor target = maids[index]' in facade
assert 'milk.PostMilk(target)' in facade and 'milk.CurrentSize(target)' in facade
assert 'milk.MilkE.InitializeMilkProperties()' in facade
assert not re.search(r'StorageUtil.SetFloatValue\((?!None, "MME.Progression.Level")', facade), 'Do not overwrite per-maid growth values'
assert 'Debug.Trace(' not in facade and 'MMELog.MasterDiagnostic(' in facade
assert 'MMEOriginalSettings.DrawBody(Self)' in mcm
# The dashboard and original controls share a page. Its exact rows are checked by the layout suite.
dashboard = mcm.split('AddHeaderOption("Dashboard & Notifications")', 1)[1].split('EndFunction', 1)[0]
assert re.search(r'MMEOriginalSettings\.DrawGeneralColumns\(Self, \d+, \d+\)', dashboard)
generator = unlocalize((ROOT / 'tools/generate_ostim_only.py').read_text())
assert "variants['MilkMCM'] = (ROOT / 'Source/MMECompatibilityOverrides/MilkMCM.psc').read_text()" in generator
build = unlocalize((ROOT / 'build-package.ps1').read_text())
assert '$scriptNames += "MMEOriginalSettings"' in build
assert {"MilkQUEST", "MilkMCM"} <= set(re.findall(r'"([^"\n]+)"', re.search(r'\$mmeCompatibilityOverrideNames = @\(([^\n]+)\)', build).group(1)))
print('PASS: 14 mirrored controls, roster selection, production preview and backend packaging')
