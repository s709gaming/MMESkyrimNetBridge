"""Exercise the generated scan and caster dispatch without writing a package."""
from pathlib import Path
import sys
from types import SimpleNamespace
import unittest
from unittest.mock import Mock, call

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from test_tentacle_tiers import translate


def generated_scan():
    page = (HERE / 'page.py').read_text()
    env = dict(source=HERE.parents[1] / 'Source/Scripts')
    exec(page[page.index('def replace('):page.index("m = (source/'MMEAlertsMCM.psc'")], env)
    exec(page[page.index("player = (source/'MMEAlertsController.psc'"):page.index('smart_registration =')], env)
    return env['player'].split('Function ScanNearbyMilkMaids(')[1].split('EndFunction')[0]


class MagicRoom(unittest.TestCase):
    def setUp(self):
        self.calls = Mock()
        self.actors = ['player', None, 'ally']
        self.quest = SimpleNamespace(MilkMaid=self.actors)
        scan = generated_scan()
        start = scan.index('Bool checkRoster')
        end = scan.index('MMESprayRoster.Observe(nearbyActors)') + len('MMESprayRoster.Observe(nearbyActors)')
        body = 'Function Tick()\n' + scan[start:end] + '\nReturn MagicMembers, NextMagicRepair\nEndFunction'
        self.env = dict(MMEState=SimpleNamespace(Milk=lambda: self.quest), MMESprayRoster=self.calls,
                        Game=SimpleNamespace(GetPlayer=lambda: 'player'), nearbyActors=self.actors,
                        PapyrusUtil=SimpleNamespace(SliceActorArray=lambda actors, i: actors[i:],
                            GetDiffActor=lambda a,b,both: set(a).symmetric_difference(b) if both else set(a)-set(b)),
                        false=False, true=True)
        exec(translate('Tick','scanTime,checkMagic,MagicMembers,NextMagicRepair',body), self.env)
        self.saved = None, 0.0

    def test_pause_validation_cannot_inflate_magic_room_time(self):
        body = generated_scan().split('MMESprayRoster.Observe(nearbyActors)', 1)[1].split('; Prompt maintenance', 1)[0]
        code = translate('Finish', '', 'Function Finish()\n' + body + '\nEndFunction')
        for key in ('magicSeconds', 'checkRoster'):
            code = code.replace(' + ' + key, ' + str(' + key + ')')
        calls = []
        env = dict(measure=True, magicStart=1, scanTime=1, activeStart=1, scanSession=3, checkRoster=False,
                   Utility=SimpleNamespace(GetCurrentRealTime=lambda:calls.append('time') or 1.25),
                   MMELog=SimpleNamespace(Elapsed=lambda *args:calls.append('validate') or 3, MasterDiagnostic=calls.append))
        exec(code, env)
        env['Finish']()
        self.assertEqual(calls, ['time', 'validate', '[Milk Magic] room seconds=0.25 | refresh=False'])
        calls.clear()
        env['measure'] = False
        env['Finish']()
        self.assertEqual(calls, [])

    def tick(self, now, due=True):
        self.saved = self.env['Tick'](now,due,*self.saved)

    def test_repair_and_wardrobe_cadence(self):
        for second in range(0,65,5):
            self.tick(second, second % 15 == 0)
        self.assertEqual(13, self.calls.Observe.call_count)
        self.assertEqual(2, self.calls.Refresh.call_count)
        self.assertEqual(3, self.calls.CheckPlayer.call_count)
        self.tick(1)
        self.assertEqual(3, self.calls.Refresh.call_count)

    def test_in_place_membership_changes(self):
        self.tick(1)
        self.actors.reverse()
        self.tick(16)
        self.assertEqual(1, self.calls.Refresh.call_count)
        self.actors[0] = 'replacement'
        self.tick(31)
        self.actors[0] = None
        self.tick(46)
        self.assertEqual(3, self.calls.Refresh.call_count)

    def test_gear_check_requires_equipped_milk_spell_and_mode_two(self):
        roster = (HERE / 'MMESprayRoster.psc').read_text().replace('Spell ', 'Actor ')
        self.env.update(MMESprayWardrobe=self.calls, SpraySpell=lambda p:'spray', JetSpell=lambda p:'jet')
        exec(translate('CheckPlayer','playerRef',roster), self.env)
        player = Mock()
        for mode in (0,1,2):
            self.calls.Mode.return_value = mode
            for hands in ((None,None), ('fire',None), ('spray',None), (None,'jet')):
                self.calls.UpdateCaster.reset_mock()
                player.GetEquippedSpell.side_effect = hands.__getitem__
                self.env['CheckPlayer'](player)
                self.assertEqual(self.calls.UpdateCaster.called,
                                 mode == 2 and ('spray' in hands or 'jet' in hands))

    def test_dispatch_preserves_order_and_combat_cleanup(self):
        roster = (HERE / 'MMESprayRoster.psc').read_text()
        roster = roster.replace('Form[] taught', 'Actor[] taught').replace('MagicEffect effect', 'Actor effect')
        roster = roster.replace(' as MagicEffect','').replace('MMESprayControl stream','Actor stream')
        self.env.update(StorageUtil=Mock(), MMEExtensionsNative=Mock(), MMESprayAssist=Mock(),
                        Game=Mock(), ActiveControl=lambda actor, effect: getattr(self.calls,actor))
        exec(translate('Observe','nearby',roster), self.env)
        room = self.env['MMEExtensionsNative'].MilkMagicRoom
        known = self.env['StorageUtil'].FormListToArray
        known.return_value = []
        self.env['Observe'](self.actors)
        room.assert_not_called()
        known.return_value = ['one','two']
        nearby = ['player','one','two']
        for status in (0,1):
            self.calls.reset_mock()
            room.return_value = [status,2,-1,3,1]
            self.env['Observe'](nearby)
            self.assertEqual(self.calls.mock_calls, [call.two.Consider(nearby,status == 0),
                                                    call.one.Consider(nearby,status == 0)])


if __name__ == '__main__':
    unittest.main()
