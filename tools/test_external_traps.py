"""Exercise the trap handlers and check the optional files in the player ZIP."""
import re
import sys
import unittest
from pathlib import Path
from types import SimpleNamespace as NS
from xml.etree import ElementTree as ET
from zipfile import ZipFile

from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'Source/Scripts'
CHOICES = ROOT / 'fomod/choices'
OPTIONS = {
    'tntr-escape': (None, ['MMETrapEscape']),
    'oshit-mimics': ('O Skyrim Has Insane Traps.esp', ['MMEOSHITMimics']),
    'omnoms-mimics': ('GR_MimicPlacer.esp', ['GR_DebugDestroyMimicEffect', 'GR_MimicScanner']),
}
ARCHIVE = None
COMPARE_PUBLISHED = False


class Escape(unittest.TestCase):
    def setUp(self):
        source = (SRC / 'MMEDungeonSurprise.psc').read_text(encoding='utf-8')
        event = source.split('Event OnKeyDown(', 1)[1].split('EndEvent', 1)[0]
        code = translate('press', 'keyCode', 'Function press(' + event + 'EndFunction')
        self.released = []
        self.state = dict(Phase=2, Closing=False, StoryPending=False, Presses=0,
                          UI=NS(IsMenuOpen=lambda _: False), IsLive=lambda: True,
                          Utility=NS(GetCurrentRealTime=lambda: 4), Deadline=10, EscapeUntil=9,
                          ReleaseTrap=self.released.append, EscapePlan=[17, 31, 30, 32, 3, 9000, 0, 3, 2])
        exec(code.replace(':\n', ':\n    global Presses\n', 1), self.state)
        self.press = self.state['press']

    def test_sequence_restarts_on_wrong_input_and_releases_once(self):
        for key in [17, 30, 32, 30]:
            self.press(key)
        self.assertFalse(self.released)
        for key in [17, 32, 30, 30]:
            self.press(key)
        self.assertEqual([True], self.released)

    def test_controller_accepts_buttons_and_directions(self):
        self.state['EscapePlan'][:4] = [266, 267, 268, 269]
        for key in [279, 269, 278]:
            self.press(key)
        self.assertEqual([True], self.released)

    def test_bar_counts_only_forward(self):
        self.state['EscapePlan'] = [17, 0, 0, 0, 10, 9000]
        for key in [17] * 9 + [31]:
            self.press(key)
        self.assertFalse(self.released)
        self.press(17)
        self.assertEqual([True], self.released)

    def test_input_blocked_by_story_timeout_or_cleanup(self):
        for change in [dict(StoryPending=True), dict(Deadline=4), dict(EscapeUntil=4),
                       dict(Closing=True), dict(Phase=3), dict(EscapePlan=None)]:
            with self.subTest(change=change):
                old = self.state.copy()
                self.state.update(change)
                self.press(17)
                self.assertEqual(0, self.state['Presses'])
                self.state.update(old)

    def test_no_literal_none_cast_to_array(self):
        for folder in [SRC, CHOICES / 'tntr-escape/Source/Scripts']:
            self.assertNotIn('Return None', (folder / 'MMETrapEscape.psc').read_text())
        self.assertNotIn('EscapePlan = None', (SRC / 'MMEDungeonSurprise.psc').read_text(encoding='utf-8'))


class Placement(unittest.TestCase):
    def test_late_worm_needs_both_actors_near_loaded_chest(self):
        source = (SRC / 'MMEChestEventPool.psc').read_text(encoding='utf-8')
        chest = NS(Is3DLoaded=lambda: True, GetParentCell=lambda: 1)
        player = NS(Is3DLoaded=lambda: True, GetParentCell=lambda: 1, GetDistance=lambda c: 20)
        target = NS(**vars(player))
        env = dict(Game=NS(GetPlayer=lambda: player))
        exec(translate('WormStillNearby', 'chest,target', source), env)
        nearby = env['WormStillNearby']
        self.assertTrue(nearby(chest, target))
        for actor in (player, target):
            actor.GetDistance = lambda c: 1025
            self.assertFalse(nearby(chest, target))
            actor.GetDistance = lambda c: 20
            actor.GetParentCell = lambda: 2
            self.assertFalse(nearby(chest, target))
            actor.GetParentCell = lambda: 1
        chest.Is3DLoaded = lambda: False
        self.assertFalse(nearby(chest, target))

    def test_only_known_pairs_and_no_second_roll(self):
        script = (CHOICES / 'oshit-mimics/Source/Scripts/MMEOSHITMimics.psc').read_text()
        pairs = re.findall(r'CheckPair\(area, (\w+), (\w+)\)', script)
        self.assertEqual(29, len(pairs))
        self.assertEqual(58, len({ref for pair in pairs for ref in pair}))
        self.assertLess(script.index('trap.GetLinkedRef() != box'), script.index('ChooseExternal('))
        scanner = (CHOICES / 'omnoms-mimics/Source/Scripts/GR_MimicScanner.psc').read_text()
        self.assertLess(scanner.index('Utility.RandomFloat() < GR_MimicChance'),
                        scanner.index('If !MMEMimicPlacement.TryOmnoms'))
        placement = (SRC / 'MMEMimicPlacement.psc').read_text(encoding='utf-8')
        scan = placement.split('MMEOSHITMimics.Scan(area)', 1)[1]
        self.assertTrue(scan.lstrip().startswith('Return'))
        self.assertIn('Game.IsPluginInstalled("TNTR.esp")', placement)


class Installer(unittest.TestCase):
    def test_escape_is_automatic_only_with_dungeons_and_tntr(self):
        config = ET.parse(ROOT / 'fomod/ModuleConfig.xml')
        folder = "folder[@source='fomod/choices/tntr-escape']"
        self.assertEqual(1, len(config.findall('.//' + folder)))
        pattern = config.find('conditionalFileInstalls/patterns/pattern/files/' + folder + '/../..')
        self.assertEqual('90', pattern.find('files/folder').get('priority'))
        gate = pattern.find("dependencies[@operator='And']")
        self.assertEqual(2, len(gate))
        self.assertIsNotNone(gate.find("flagDependency[@flag='mmeDungeonResources'][@value='true']"))
        self.assertIsNotNone(gate.find("fileDependency[@file='TNTR.esp'][@state='Active']"))

    def test_choices_are_opt_in_and_need_their_plugins(self):
        config = ET.parse(ROOT / 'fomod/ModuleConfig.xml')
        step = config.find(".//installStep[@name='Optional trap compatibility']")
        self.assertIsNotNone(step.find("visible/flagDependency[@flag='mmeDungeonResources'][@value='true']"))
        visible = step.find("visible[@operator='And']")
        self.assertIsNotNone(visible.find("fileDependency[@file='TNTR.esp'][@state='Active']"))
        addons = visible.findall("dependencies[@operator='Or']/fileDependency[@state='Active']")
        self.assertEqual({plugin for plugin, _ in OPTIONS.values() if plugin}, {a.get('file') for a in addons})
        group = step.find("optionalFileGroups/group[@type='SelectAny']")
        self.assertEqual(2, len(group.findall('plugins/plugin')))
        for option, (plugin, _) in OPTIONS.items():
            if not plugin:
                continue
            folder = f'fomod/choices/{option}'
            entries = [p for p in group.findall('plugins/plugin')
                       if p.find(f"files/folder[@source='{folder}']") is not None]
            self.assertEqual(1, len(entries))
            self.assertTrue(entries[0].get('name').endswith('— Compatibility'))
            gate = entries[0].find('typeDescriptor/dependencyType')
            self.assertEqual('NotUsable', gate.find('defaultType').get('name'))
            pattern = gate.find('patterns/pattern')
            self.assertEqual('Optional', pattern.find('type').get('name'))
            active = pattern.findall("dependencies[@operator='And']/fileDependency[@state='Active']")
            self.assertEqual({'TNTR.esp', plugin} - {None}, {p.get('file') for p in active})

    def test_player_files(self):
        if ARCHIVE is None:
            self.skipTest('Pass the player ZIP to verify its contents')
        with ZipFile(ARCHIVE) as z:
            self.assertEqual(z.read('fomod/ModuleConfig.xml'), (ROOT / 'fomod/ModuleConfig.xml').read_bytes())
            for name in z.namelist():
                self.assertNotIn('mimic-compat-sdk', name)
                self.assertNotIn(Path(name).stem.lower(), {'tntrmcm', 'tntrcontrollerscript', 'mmetrapqa'})
            for option, (_, scripts) in OPTIONS.items():
                root = CHOICES / option
                for path in root.rglob('*'):
                    if path.is_file():
                        key = path.relative_to(ROOT).as_posix()
                        packaged, local = z.read(key), path.read_bytes()
                        if COMPARE_PUBLISHED and path.suffix == '.pex' and packaged != local:
                            from verify_ostim_pairs import compare_pex
                            compare_pex(key, local, packaged)
                        else:
                            self.assertEqual(packaged, local, path)
                for script in scripts:
                    pex = f'Scripts/{script}.pex'
                    patched = z.read(f'fomod/choices/{option}/{pex}')
                    self.assertTrue(patched)
                    if script.startswith('MME'):
                        self.assertNotEqual(patched, z.read(pex))
                        self.assertEqual(z.read(pex), (ROOT / pex).read_bytes())
                        self.assertEqual(z.read(f'Source/Scripts/{script}.psc'), (SRC / (script + '.psc')).read_bytes())
                    else:
                        self.assertNotIn(pex, z.namelist())
            self.assertEqual(z.read(next(n for n in z.namelist() if n.lower() == 'docs/developer/dungeon-surprises.md')), (ROOT / 'docs/developer/Dungeon-Surprises.md').read_bytes())


if __name__ == '__main__':
    if len(sys.argv) > 1 and not sys.argv[1].startswith('-'):
        ARCHIVE = sys.argv.pop(1)
        if sys.argv[1:2] == ['--compare-published']:
            COMPARE_PUBLISHED = True
            sys.argv.pop(1)
    unittest.main()
