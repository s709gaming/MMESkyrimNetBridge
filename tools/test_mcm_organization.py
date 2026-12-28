"""Check page ownership and SkyUI buffer positions for the current MCM layout.

This models drawing calls only, not Papyrus execution or live game behavior.
Flags do not change slot occupancy. Missing-MME helper alternatives are omitted
from the full/available layout, which exercises the largest control count.
"""
from localization_contract import unlocalize
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
MCM = unlocalize((ROOT / 'Source/Scripts/MMEAlertsMCM.psc').read_text())
FACADE = unlocalize((ROOT / 'Source/Scripts/MMEOriginalSettings.psc').read_text())


def function(source, name):
    match = re.search(r'(?m)^Function ' + name + r'\([^\n]*\)(?: Global)?\n(.*?)^EndFunction', source, re.S | re.M)
    assert match, name
    return match[1]


builders = dict(re.findall(r'(?ms)^Function (Draw\w+Page)\(\)\n(.*?)^EndFunction', MCM))
assert len(builders) == 11
service = function(MCM, 'DrawProstitution')
assert 'SetCursorPosition(1)' in service and 'DrawFollowers()' in service
for setting in ('PlayerPay','NPCPay','LevelBonus','ExcludeMaids','DemandBonus','CrazeBonus','MinFullness','MaleChance','Feed','Show','Sex'):
    state = 'SetPatron' + setting
    assert service.count('"' + state + '"') == 1 and 'State ' + state in MCM
for state in ('SetWorkIncome', 'SetWorkCooldown', 'SetWorkEncounters'):
    assert service.count('"' + state + '"') == 1 and 'State ' + state in MCM
assert service.count('AddSliderOptionST(') == 25 and service.count('AddToggleOptionST(') == 7 and 'SetRandomPatronPoses' in service
assert 'If Game.GetModByName("MMESprayTest.esp") != 255\n        AddSliderOptionST("SetPatronSplash"' in service
assert service.index('"Player Solicitation"') < service.index('"SetPlayerPatrons"') < service.index('"SetPlayerPatronRange"') < service.index('If MMEActorManagerAPI.Get()')
pages = function(MCM, 'SetPageNames')
assert 'Pages[1] = "Prostitution "' in pages and 'Pages[11] = "Troubleshoot "' in pages
assert '"Sex "' in service and '"Recovery "' in MCM
assert 'SetPatronRequireFullness' not in service
reset = MCM.split('Event OnPageReset(String page)')[1].split('EndEvent')[0]
assert 'If Pages.Length != 12' in reset and 'SetPageNames()' in reset
assert 'Pages[4] = "Movement"' in pages and 'page == Pages[4] || page == "Movement"' in reset
assert 'CurrentPage == Pages[9]' in MCM and 'Pages[9] = "Traps & Curses"' in pages
for label in ('Milk Weight', 'Movement Speed', 'Breast Bounce Reactions', 'Jump Sounds', 'Movement Sounds', 'Shared Settings', 'Below Threshold ', 'Threshold to Full', 'Full Capacity'):
    assert f'AddHeaderOption("{label}")' in builders['DrawMovementPage'], label
    assert f'AddHeaderOption("{label}")' not in builders['DrawBodyPage'], label
assert 'followerRows = None' not in reset
for field, size in [('followerRows',20), ('movementSoundMenus',9), ('movementSoundVolumes',9),
                    ('movementGroupMenus',3), ('tentacleChanceOptions',4), ('tentacleDurationOptions',4)]:
    assert f'{field} = Utility.CreateIntArray({size}, -1)' in reset
assert 'new String[12]' in pages and 'Prostitution' in pages and 'MMEActorManagerAPI.Get()' not in pages and 'nimations' not in pages
assert '"Debug"' not in pages and '"Armor Reactions"' in pages

homes = {

    'installedBackendOption': 'DrawGeneralPage',
    'masterEnableOption': 'DrawGeneralPage',
    'ostimStatusOption': 'DrawGeneralPage',
    'ostimBreastfeedingOption': 'DrawGeneralPage',
    'ostimBreastfeedingDurationOption': 'DrawMilkDrinkingPage',
    'playerDrinkAnimationOption': 'DrawMilkDrinkingPage',
    'npcDrinkAnimationOption': 'DrawMilkDrinkingPage',
    'capacityOption': 'DrawBodyPage',
    'pollingIntervalOption': 'DrawBodyPage',
    'playerFullSelfMilkAnimationOption': 'DrawBodyPage',
    'npcFullSelfMilkAnimationOption': 'DrawBodyPage',
    'breastBounceIntervalOption': 'DrawMovementPage',
    'timedArmorDurationOption': 'DrawArmorPage',
    'timedArmorReleaseOption': 'DrawTroubleshootPage',
    'playerLivingArmorEquipAnimationOption': 'DrawArmorThoughtsPage',
}
for control in ('enableNippleSoreness', 'sorenessNotifications', 'sorenessMoans', 'sorenessHourlyCap', 'sorenessRecoveryHours', 'sorenessDelay', 'sorenessOpacity2', 'sorenessOpacity3', 'sorenessOpacity4'):
    state = MCM.split('State ' + control + '\n', 1)[1].split('EndState', 1)[0]
    assert 'OnHighlightST()' in state and 'SetInfoText(' in state, control
assignments = {}
for page, text in builders.items():
    for option in re.findall(r'(?m)^\s*(\w+) = Add\w+Option\(', text):
        assert option not in assignments, f'Duplicate control: {option}'
        assignments[option] = page
for option, page in homes.items():
    assert assignments.get(option) == page, (option, assignments.get(option), page)
assert 'regularChestMilkMaidChanceOption' not in assignments
assert assignments['regressionOption'] == 'DrawTroubleshootPage'
assert assignments['femaleVoiceOption'] == assignments['soundsOption']
assert assignments['feedingAnimationOption'] == 'DrawMilkDrinkingPage'
assert assignments['smartNarrationOption'] == 'DrawSkyrimNetPage'
assert len(assignments) == 251
assert 'DrawDebugPage' not in MCM and 'Verbose Papyrus Logging' not in MCM
trouble = builders['DrawTroubleshootPage']
regular, gated = trouble.split('If MMEDevQuickStart.Enabled()', 1)
def options(text):
    return set(re.findall(r'(?m)^\s*(\w+) = Add\w+Option\(', text))
assert options(regular) == {
    'diagnosticInstallStatusOption', 'diagnosticOStimStatusOption', 'diagnosticSexLabStatusOption',
    'diagnosticGateStatusOption', 'papyrusTraceOption', 'createBugReportOption', 'narrationReloadOption',
    'flushSpecialArmorOption', 'timedArmorReleaseOption', 'timedNPCArmorReleaseOption',
}
assert options(gated) == options(gated.split('EndIf', 1)[0]) == {'regressionOption', 'diagnosticSummaryOption'}
assert 'If MMELog.HasDiagnostics()' in gated
runner = MCM.split('String Function RunDeveloperRegression(', 1)[1].split('EndFunction', 1)[0]
assert runner.index('If !MMEDevQuickStart.Enabled()') < runner.index('If regressionRunning') < runner.index('MMERegressionTests.RunAll()')
assert 'RunDeveloperRegression(True)' in MCM and 'Return RunDeveloperRegression()' in MCM
assert MCM.count('MMERegressionTests.RunAll()') == 1
reset = MCM.split('Event OnPageReset(', 1)[1].split('EndEvent', 1)[0]
assert options(MCM) <= set(re.findall(r'(?m)^\s*(\w+) = -1$', reset))

assert 'dungeonTrapKeyOption' not in assignments
assert assignments['patronEncounterOption'] == 'DrawGeneralPage'
for option in ('moraArmorChestTrapOption', 'moraArmorOutsideRegionOption'):
    assert assignments[option] == 'DrawTrapsPage'
assert assignments['createBugReportOption'] == 'DrawTroubleshootPage'
assert assignments['flushSpecialArmorOption'] == 'DrawTroubleshootPage'
assert assignments['milkFullnessIdlesOption'] == 'DrawBodyPage'
assert assignments['movementPollingOption'] == 'DrawMovementPage'
assert assignments['movementNPCOption'] == 'DrawMovementPage'
assert assignments['movementNPCVolumeOption'] == 'DrawMovementPage'
assert 'MMESexLabBreastfeedingBackend.GetBackendName()' in MCM
highlight = MCM.split('Event OnOptionHighlight(Int option)', 1)[1].split('EndEvent', 1)[0]
for option in assignments:
    assert re.search(r'\b' + re.escape(option) + r'\b', highlight), f'Missing menu help for {option}'
for name, body in re.findall(r'(?ms)^State (\w+)\s*$(.*?)^EndState', MCM):
    assert re.search(r'(?s)Event OnHighlightST\(\).*?SetInfoText\(', body), f'Missing state help for {name}'
ostim_help = highlight.split('option == ostimBreastfeedingOption', 1)[1].split('EndIf', 1)[0]
assert 'Other scenes use your installed framework' in ostim_help
assert 'Milk Mastery (Maid Slots)' in FACADE and 'unlocks more Milk Maid slots' in MCM


def draw(text, cursor, occupied, variables=None):
    variables = dict(variables or {})
    if "movementPositions" not in variables:
        positions = re.findall(r"movementPositions\[(\d+)\] = (\d+)", text)
        if positions:
            variables["movementPositions"] = [int(v) for _, v in sorted(positions, key=lambda pair: int(pair[0]))]
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        line = lines[i].strip()
        if line.startswith('While movementRow < '):
            end = next(n for n in range(i + 1, len(lines)) if lines[n].strip() == 'EndWhile')
            for row in range(int(re.search(r'< (\d+)',line)[1])):
                cursor = draw('\n'.join(lines[i + 1:end]), cursor, occupied, dict(variables, movementRow=row))
            i = end + 1
            continue
        if line.startswith('While tierIndex < 4'):
            end = next(n for n in range(i + 1, len(lines)) if lines[n].strip() == 'EndWhile')
            for tier in range(4):
                cursor = draw('\n'.join(lines[i + 1:end]), cursor, occupied, dict(variables, tierIndex=tier))
            i = end + 1
            continue
        if line.startswith('DrawTrapEffects('):
            kind = int(re.fullmatch(r'DrawTrapEffects\((\d)\)', line)[1])
            include = True
            rows = []
            for effect_line in function(MCM, 'DrawTrapEffects').splitlines():
                clause = effect_line.strip()
                if clause.startswith('If kind'):
                    include = (kind == 3) if '==' in clause else (kind != 3)
                elif clause == 'Else':
                    include = not include
                elif clause == 'EndIf':
                    include = True
                elif include:
                    rows.append(effect_line)
            effect_controls = [row for row in rows if 'AddToggleOptionST' in row]
            assert len(effect_controls) == (2 if kind == 3 else 6)
            cursor = draw('\n'.join(rows), cursor, occupied)
        elif 'DrawMilkLeakOptions()' in line:
            cursor = draw(function(MCM, 'DrawMilkLeakOptions'), cursor, occupied)
        elif 'MMEOriginalSettings.DrawBody(Self)' in line:
            cursor = draw(function(FACADE, 'DrawBody'), cursor, occupied)
        elif 'MMEOriginalSettings.DrawGeneralColumns(Self,' in line:
            row, right = map(int, re.search(r'Self, (\d+), (\d+)', line).groups())
            cursor = draw(function(FACADE, 'DrawGeneralColumns'), cursor, occupied, {'firstRow': row, 'rightRow': right})
        elif 'SetCursorPosition(' in line:
            expression = re.search(r'SetCursorPosition\((.*)\)', line)[1]
            assert re.fullmatch(r'[\w\s+*()\[\]]+', expression), expression
            cursor = eval(expression, {'__builtins__': {}}, variables)
        elif re.search(r'\bAdd\w+Option(?:ST)?\(', line):
            if '"Original MME settings", "Unavailable"' not in line:
                assert 0 <= cursor < 128, f'SkyUI buffer overflow: {cursor} {line}'
                assert cursor not in occupied, f'Overlapping controls at {cursor}: {occupied.get(cursor)} / {line}'
                occupied[cursor] = line
                cursor += 2
        i += 1
    return cursor


# Match SkyUI's two-column cursor for every follower count, with and without Milk Magic.
left, rest = service.split('If MMEActorManagerAPI.Get()')
right, offers = rest.split('SetCursorPosition(buyerRow * 2)')
assert 'Int rightRows = DrawFollowers() + 4' in right and 'If rightRows > buyerRow' in right
assert 'buyerRow = rightRows' in right and 'buyerRow += 1' in left
assert left.index('Player Solicitation') < left.index('Bottled Milk Offers') < left.index('"Demand Chance Bonus"')
for spray in (False, True):
    rows = int(re.search(r'Int buyerRow = (\d+)', left)[1]) + int(spray)
    for follower_count in range(-1, 20):  # -1 means no follower add-on
        slots = {}
        controls = '\n'.join(line for line in left.splitlines() if spray or 'SetPatronSplash' not in line)
        assert draw(controls, 0, slots) == rows * 2
        right_rows = 0
        if follower_count >= 0:
            follower = '\n'.join(['AddTextOption("Follower")'] * (5 + follower_count))
            end = draw(right.replace('DrawFollowers()', '\n' + follower + '\n'), 1, slots)
            right_rows = (end - 1) // 2
            assert right_rows == 9 + follower_count
        top = max(rows, right_rows)
        draw(offers, top * 2, slots, {"buyerRow": top})
        assert 'Individual Buyers' in slots[top * 2] and 'Wholesale Buyers' in slots[top * 2 + 1]
        assert 'Minimum Bottles' in slots[top * 2 + 11]
print('PASS: Bottled Milk Offers, both columns aligned in all 40 follower and spell configurations')

for page, text in builders.items():
    occupied = {}
    if page == 'DrawTrapsPage':
        overview, details = text.split('    If trapSection == 0\n')
        panels = re.split(r'^    (?:ElseIf trapSection == [1-5]|Else)$', details, flags=re.M)
        assert len(panels) == 6
        for panel in panels:
            slots = {}
            draw(overview + panel, 0, slots)
            if len(slots) > len(occupied):
                occupied = slots
    else:
        draw(text, 0, occupied)
    if page in ('DrawBodyPage', 'DrawMovementPage'):
        assert max(occupied) < 64, f'{page} exceeds 32 rows'
    if page == 'DrawGeneralPage':
        assert 'masterEnableOption' in occupied[2] and 'Fast Travel' in occupied[4]
        assert 'MME Quick Settings' not in FACADE
        assert set(occupied) == set(range(34))
        assert "MCP Notifications" in occupied[9]
    print(f'PASS: {page}: {len(occupied)} drawing slots; no overlap or buffer overflow')
print(f'PASS: 12 pages including shared Prostitution and follower controls, {len(assignments)} named controls plus nine movement-route bindings; ownership and troubleshooting')

# Players should be able to find the setting named in each hint.
for setting in ('Allow Milk Maids to Find Patrons', 'Sound Volume', 'Diagnostic Logging',
                'Create Bug Report'):
    assert re.search(r'Add\w+Option\("' + re.escape(setting) + '"', MCM), setting
    assert re.search(r'SetInfoText\("[^"]*' + re.escape(setting), MCM), setting
for text in re.findall(r'(?:SetInfoText|Add\w+Option)\("([^"]*)"', MCM):
    for stale in ('Milk Maid Patron Offers', 'Moaning Sound Volume', 'Skyrim.Net', 'Dialogue Bus', 'Bus Stop', 'bus stop', 'Papyrus footprints'):
        assert stale not in text, text

# The compiler corrupts curly apostrophes. Papyrus also reuses the first
# spelling of a string, so shared captions need a distinct display key.
for script in ("MMEAlertsMCM", "MMEOriginalSettings", "MMEMenuCatalog"):
    source = (ROOT / "Source/Scripts" / (script + ".psc")).read_text(encoding="utf-8-sig")
    for literal in re.findall(r'"([^"\n]+)"', source):
        assert literal.isascii(), (script, literal)
    compiled = ROOT / "Scripts" / (script + ".pex")
    if compiled.exists():
        binary = compiled.read_bytes()
        assert "â€™".encode() not in binary, script
for label in ("Economy", "General", "Below Threshold", "Breastfeeding", "Milk Show",
              "Chest Trap Mix", "Milk Maid Curse", "Milk Drink", "Dungeon Worm",
              "Notifications", "Shared Cooldown", "Prostitution", "SkyrimNet", "Troubleshoot"):
    assert f'"{label} "' in MCM + FACADE, label
