"""Exercise player penalties at the Papyrus/storage/native boundaries."""
from pathlib import Path
import re
from types import SimpleNamespace as NS
import unittest
from unittest.mock import Mock

from test_tentacle_tiers import Memory, translate


ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / 'Source/Scripts/MMEBodyEffects.psc').read_text()


class BodyGate:
    """Mimic PromptRefreshGate.h. A second owner asks the first for a replay."""
    def __init__(self):
        self.owner = None
        self.dirty = False
        self.ends = []

    def BeginBodyUpdate(self):
        if self.owner:
            self.dirty = True
            return 0
        self.owner = 123
        return self.owner

    def EndBodyUpdate(self, token, replay):
        assert token == self.owner
        self.ends.append(replay)
        dirty, self.dirty = self.dirty, False
        if dirty and replay:
            return 1
        self.owner = None
        return 2 if dirty else 0


class BodyEffects(unittest.TestCase):
    def setUp(self):
        self.store = Memory()
        self.gate = BodyGate()
        self.settings = dict(enableCustomMilkSpeedDebuff=1, enableCustomMilkWeight=1)
        self.milk = 5.0
        self.capacity = 10.0
        self.level = 0
        self.registered = True
        self.values = dict(SpeedMult=114.0, CarryWeight=435.0)
        self.writes = []
        self.on_write = lambda: None
        def modify(key, delta):
            self.writes.append((key, delta))
            self.values[key] += delta
            self.on_write()
        self.player = NS(ModActorValue=modify)
        def get(file, key, default):
            return self.settings.get(key,default)
        self.env = dict(StorageUtil=self.store, MMEExtensionsNative=self.gate,
                        MMELog=NS(IsDiagnosticEnabled=lambda:False), Record=Mock(),
                        Game=NS(GetPlayer=lambda: self.player), Quest=NS(GetQuest=lambda name: object()),
                        MMEAlertsController=NS(IsExtensionsEnabled=lambda: self.settings.get('enableMMEExtensions',1) == 1),
                        MMEArmorScript=NS(IsMMEMilkMaid=lambda p,q:self.registered),
                        JsonUtil=NS(GetIntValue=get, GetFloatValue=get),
                        MME_Storage=NS(getMilkMaximum=lambda p:self.capacity, getMilkCurrent=lambda p:self.milk,
                                       getMaidLevel=lambda p:self.level),
                        AlarmOnce=Mock(), RefreshDisplayEffects=Mock())
        # Keep quoted semicolons out of the test translator's comment parser.
        source = re.sub(r'"[^"\n]*"',lambda m:m[0].replace(';',','),SOURCE)
        self.script = source = re.sub(r'(?m)^( +)Trace\(.*$', r'\1Record()', source)
        for name, args in (
            ('SettingsFile',''), ('SpeedOwnedKey',''), ('WeightOwnedKey',''), ('IsAnyFeatureEnabled',''),
            ('Clamp','value,minimum,maximum'), ('ApplyOwnedModifier','player,actorValue,keyName,requestedPenalty'),
            ('RemovePenalties','player,source'), ('ApplyPenalties','player,source'),
            ('UpdatePenalties','player,source,clear'), ('Reconcile','source'), ('ClearOwnedEffects','player,source'),
        ):
            exec(translate(name,args,source), self.env)
        self.reconcile = self.env['Reconcile']

    def test_reconciliation_skips_trace_when_disabled(self):
        self.reconcile('off')
        self.env['Record'].assert_not_called()
        self.env['MMELog'].IsDiagnosticEnabled = lambda: True
        self.reconcile('on')
        self.env['Record'].assert_called_once_with()

    def test_unchanged_state_does_not_touch_actor_values(self):
        self.reconcile('first')
        for _ in range(10):
            self.reconcile('same')
        self.assertEqual(self.writes, [('SpeedMult',-3),('CarryWeight',-5)])
        self.assertIsNone(self.gate.owner)

    def test_only_the_delta_is_applied_and_external_modifiers_survive(self):
        self.reconcile('half')
        self.values['SpeedMult'] += 8
        self.values['CarryWeight'] -= 10
        self.milk = 10
        self.reconcile('full')
        self.assertEqual(self.writes[2:], [('SpeedMult',-7),('CarryWeight',-5)])
        self.env['ClearOwnedEffects'](self.player,'stop')
        self.env['ClearOwnedEffects'](self.player,'already stopped')
        self.assertEqual(self.values, dict(SpeedMult=122,CarryWeight=425))
        self.assertFalse(self.store.values)

    def test_within_band_weights_and_maid_level(self):
        self.level = 50
        self.settings.update(enableMaidLevelSpeedScaling=1, milkWeightMultiplier=2)
        self.reconcile('half')
        self.milk = 5.25
        self.reconcile('same tier')
        self.assertEqual(self.writes, [('SpeedMult',-4.5),('CarryWeight',-10),('CarryWeight',-.5)])
        self.milk = 11
        self.reconcile('overfull')
        self.assertEqual(self.values, dict(SpeedMult=99, CarryWeight=413))

    def test_invalid_state_removes_both_penalties(self):
        for reason in ('disabled','removed','invalid','empty'):
            with self.subTest(reason=reason):
                self.registered, self.capacity, self.milk = True,10,5
                self.settings['enableMMEExtensions'] = 1
                self.reconcile('activate')
                if reason == 'disabled':
                    self.settings['enableMMEExtensions'] = 0
                elif reason == 'removed':
                    self.registered = False
                elif reason == 'invalid':
                    self.capacity = 0
                else:
                    self.milk = -1
                self.reconcile(reason)
                self.assertEqual(self.values, dict(SpeedMult=114,CarryWeight=435))
                self.assertFalse(self.store.values)

    def test_multiple_concurrent_updates_replay_once(self):
        def overlap():
            self.on_write = lambda: None
            for self.milk in (6,8,10):
                self.reconcile('payment')
        self.on_write = overlap
        self.reconcile('cycle')
        self.assertEqual(self.values, dict(SpeedMult=104,CarryWeight=425))
        self.assertEqual(self.gate.ends,[True,False])
        self.assertIsNone(self.gate.owner)

    def test_disable_while_applying_does_not_leave_a_penalty(self):
        def disable():
            self.on_write = lambda: None
            self.settings['enableMMEExtensions'] = 0
            self.env['ClearOwnedEffects'](self.player,'disabled')
        self.on_write = disable
        self.reconcile('cycle')
        self.assertEqual(self.values, dict(SpeedMult=114,CarryWeight=435))
        self.assertFalse(self.store.values)
        self.assertEqual(self.gate.ends,[True,False])

    def overlap_during_replay(self, action):
        display = self.env['RefreshDisplayEffects']
        def on_replay(*args):
            display.side_effect = None
            action()
        def queue_replay(*args):
            display.side_effect = on_replay
            self.milk = 10
            self.reconcile('queue')
        display.side_effect = queue_replay
        self.reconcile('owner')

    def test_disable_extensions_during_replay(self):
        def disable():
            self.settings['enableMMEExtensions'] = 0
            self.env['ClearOwnedEffects'](self.player,'disabled')
        self.overlap_during_replay(disable)
        self.assertEqual(self.values, dict(SpeedMult=114,CarryWeight=435))
        self.assertFalse(self.store.values)
        self.assertEqual(self.gate.ends,[True,False,False])
        self.assertIsNone(self.gate.owner)

    def test_disabling_last_feature_during_replay(self):
        def disable():
            self.settings.update(enableCustomMilkWeight=0,enableCustomMilkSpeedDebuff=0)
            self.reconcile('settings')
        self.overlap_during_replay(disable)
        self.assertEqual(self.values, dict(SpeedMult=114,CarryWeight=435))
        self.assertFalse(self.store.values)
        self.assertEqual(self.gate.ends,[True,False,False])

    def test_other_save_magnitude_is_repaired_once(self):
        ability = Mock()
        ability.GetNthEffectMagnitude.side_effect = [3.0,10.0]
        self.env['Game'].GetFormFromFile = lambda *args:ability
        self.player.HasSpell = lambda spell:True
        self.player.RemoveSpell = Mock()
        self.player.AddSpell = Mock(return_value=True)
        self.store.SetFloatValue(None,'display',10.0)
        script = self.script.replace('Spell displayAbility =','Actor displayAbility =').replace(' as Spell','')
        exec(translate('RefreshOneDisplay','player,localFormID,displayName,displayKey,magnitude',script),self.env)
        for _ in range(2):
            self.env['RefreshOneDisplay'](self.player,0x8C1,'Milk Burden','display',10.0)
        ability.SetNthEffectMagnitude.assert_called_once_with(0,10.0)
        self.player.AddSpell.assert_called_once_with(ability,False)
        self.player.RemoveSpell.assert_called_once_with(ability)
        self.assertFalse(self.writes)

    def test_pending_enabled_updates_stop_after_one_replay(self):
        self.overlap_during_replay(lambda: self.reconcile('same settings'))
        self.assertEqual(self.values, dict(SpeedMult=104,CarryWeight=425))
        self.assertEqual(self.gate.ends,[True,False])
        self.assertIsNone(self.gate.owner)


if __name__ == '__main__':
    unittest.main()
