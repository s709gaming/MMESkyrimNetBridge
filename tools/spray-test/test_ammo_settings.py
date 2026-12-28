"""Run the generated Milk Magic settings against disposable save data."""
from pathlib import Path
import json
import math
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import Mock

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from test_tentacle_tiers import Memory, translate


class SettingName(str):
    """Papyrus converts numbers to text when adding them to a setting name."""
    def __add__(self, value):
        return SettingName(str(self) + str(value))


class AmmoSettings(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        scratch = tempfile.TemporaryDirectory()
        cls.addClassCleanup(scratch.cleanup)
        folder = Path(scratch.name)
        subprocess.run([sys.executable, '-B', HERE/'page.py', folder, folder/'layer'], check=True)
        source = (folder/'MMESpraySettings.psc').read_text(encoding='utf-8')
        cls.locales = folder/'layer/SKSE/Plugins/StorageUtilData/MMEAlerts/Localization'
        cls.menu = (folder/'MMEAlertsMCM.psc').read_text(encoding='utf-8')
        # Diagnostics rely on Papyrus string coercion.
        source = '\n'.join(line for line in source.splitlines() if not line.lstrip().startswith('MMELog.'))
        functions = {
            'Key':'i', 'Initial':'i', 'Maximum':'i', 'Low':'i', 'StepSize':'i', 'Read':'i',
            'BaseSlot':'variation', 'High':'i', 'Count':'', 'ArmorMode':'', 'Snapshot':'p,npc', 'ResetValue':'i',
            'Rate':'start,peak,cap,growth=100', 'ConvertOld':'p,i', 'StoreConverted':'p,i,value',
            'Inherit':'p,oldKey,newKey', 'SplitDefaults':'p', 'UpgradeDefault':'p,slot,oldValue',
            'UpgradePlayer':'p', 'UpgradeScaling':'p', 'Write':'i,amount',
            'FlatPower':'baseValue,percent', 'UpgradePower':'p,i,oldKey,oldDefault,damage,healing=0',
            'UpgradePercent':'p', 'LegacyBase':'p,i', 'PrepareScaling':'p', 'Setting':'name="",amount=-1',
            'Scale':'level,maid,baseValue,perLevel,perMaid', 'Power':'p', 'Preview':'p',
        }
        cls.generated = '\n'.join(translate(name, args, source) for name,args in functions.items())

    def setUp(self):
        self.store = Memory()
        self.store.HasIntValue = self.store.HasFloatValue
        self.player = Mock()
        self.player.GetLevel.return_value = 11
        self.store.UnsetIntValue = self.store.UnsetFloatValue
        self.power = Mock()
        env = dict(StorageUtil=self.store, Game=SimpleNamespace(GetPlayer=lambda:self.player),
                   MMEExtensionsAPI=SimpleNamespace(GetMilkMaidLevel=lambda _:10),
                   MMEExtensionsNative=SimpleNamespace(MilkSpellPower=self.power), Help=lambda i:'help',
                   Math=SimpleNamespace(Floor=math.floor), true=True, false=False)
        exec(self.generated, env)
        self.api = SimpleNamespace(**env)

    def seed(self, **values):
        for key,value in values.items():
            self.store.SetIntValue(self.player, 'MMESpray.'+key, value)

    def upgrade(self):
        self.api.SplitDefaults(self.player)
        self.api.UpgradePlayer(self.player)
        self.api.UpgradeScaling(self.player)

    def test_fresh_save_scaling(self):
        self.upgrade()
        self.assertEqual([40,50,70,50,20,50,35,50], [self.api.Read(i) for i in range(74,82)])
        self.assertEqual([8,8,20,20,4,10], [self.api.Read(i) for i in (34,35,40,41,72,47)])
        self.assertEqual(0, self.api.ArmorMode())
        self.assertEqual([15,5,15,5], [self.api.Read(i) for i in range(50,54)])

    def test_default_percent_save_uses_new_defaults(self):
        self.seed(PercentScaling=1, TwoHanded=1, sprayCharacterBonus=70, blastCharacterBonus=25,
                  npcSprayCharacterBonus=70, npcBlastCharacterBonus=25, lanceDamage=25, lanceHeal=25,
                  npcLance=13, sprayMaidBonus=10, blastMaidBonus=0, npcSprayMaidBonus=65, npcBlastMaidBonus=95)
        self.upgrade()
        self.assertEqual([40,10,70,0,20,65,35,95], [self.api.Read(i) for i in range(74,82)])
        self.assertEqual([20,20,10], [self.api.Read(i) for i in (40,41,47)])

    def test_custom_percent_base_and_disabled_channels(self):
        self.seed(PercentScaling=1, TwoHanded=1, sprayCharacterBonus=45, sprayDamage=0, sprayHeal=15,
                  blastCharacterBonus=80, lanceDamage=9, lanceHeal=0, npcSprayCharacterBonus=200,
                  npcSprayBase=30, npcBlastCharacterBonus=0, npcLance=13)
        self.upgrade()
        # 0.675 rounds up to 0.70, 0.72 down to 0.70. A disabled bonus stays off.
        self.assertEqual([70,70,200,0], [self.api.Read(i) for i in (74,76,78,80)])
        self.assertEqual([0,15,9,0,30,13], [self.api.Read(i) for i in (34,35,40,41,72,47)])
        self.assertTrue(self.api.Write(74,0))
        self.assertTrue(self.api.Write(40,25))
        self.assertTrue(self.api.Write(80,5))
        after = self.store.values.copy()
        self.upgrade()
        self.assertEqual(after, self.store.values)

    def test_custom_rate_retains_implicit_jet_bases(self):
        self.seed(PercentScaling=1, TwoHanded=1, blastCharacterBonus=35, npcBlastCharacterBonus=60)
        self.upgrade()
        self.assertEqual([25,25,13,90,80], [self.api.Read(i) for i in (40,41,47,76,80)])

    def test_new_power_beats_older_rate_and_cap(self):
        self.seed(sprayCharacterPower=0, blastCharacterPower=15, sprayCharacterBonus=90,
                  blastCharacterBonus=45, sprayMax=150, lanceMax=210, npcSprayCharacterPower=185,
                  npcBlastCharacterPower=0, npcCap=100)
        self.upgrade()
        self.assertEqual([0,15,185,0], [self.api.Read(i) for i in (74,76,78,80)])
        self.assertEqual([20,20,10], [self.api.Read(i) for i in (40,41,47)])

    def test_old_jet_caps_preserve_custom_progression_without_overriding_new_edits(self):
        self.seed(lanceCap=101, npcCap=101)
        self.upgrade()
        # With no saved base sliders the old caps used 25 and 13 per shot.
        self.assertEqual([25,25,13,100,45], [self.api.Read(i) for i in (40,41,47,76,80)])
        self.assertTrue(self.api.Write(76,0))
        self.assertTrue(self.api.Write(80,160))
        self.upgrade()
        self.assertEqual([0,160], [self.api.Read(i) for i in (76,80)])

    def test_menu_or_power_read_before_sync_uses_the_migrated_values(self):
        npc = Mock()
        npc.GetLevel.return_value = 37
        for actor,level in ((self.player,11),(npc,37)):
            for getter in (self.api.Preview,self.api.Power):
                self.store.values.clear()
                self.power.reset_mock()
                self.seed(PercentScaling=1, TwoHanded=1, sprayCharacterBonus=65, blastCharacterBonus=35)
                getter(actor)
                self.assertEqual((level,10,8,50,50),self.power.call_args_list[0].args)
                if getter == self.api.Preview:
                    self.assertEqual((level,10,25,90,50),self.power.call_args_list[2].args)
                self.assertTrue(all(owner is self.player for owner,_ in self.store.values))

    def test_mcp_read_before_sync_migrates_once_and_retired_writes_are_inert(self):
        self.seed(PercentScaling=1, TwoHanded=1, blastCharacterBonus=20, lanceDamage=30)
        before = self.store.values.copy()
        for prefix in ('spray','blast','npcSpray','npcBlast'):
            retired = self.api.Setting(prefix+'CharacterBonus',100)
            self.assertIn('retired',retired)
            self.assertIn(prefix+'CharacterPower',retired)
        self.assertEqual(before,self.store.values)
        key = SettingName('blastCharacterPower')
        self.assertIn('blastCharacterPower=60 [Player]',self.api.Setting(key))
        after = self.store.values.copy()
        self.api.Setting(key)
        self.upgrade()
        self.assertEqual(after,self.store.values)

    def test_old_caster_replaces_cached_percentages_once_then_observes_menu_edits(self):
        self.seed(PercentScaling=1, TwoHanded=1, Revision=5, blastCharacterBonus=35)
        # A saved effect can already have all 92 slots and the same revision.
        old = [0]*92
        old[76] = 35
        calls = Mock(wraps=self.api)
        env = dict(owner=self.player, Game=SimpleNamespace(GetPlayer=lambda:self.player),
                   MMESpraySettings=calls, StorageUtil=self.store, true=True, false=False,
                   flatOptions=False, options=old, revision=5)
        source = (HERE/'MMESprayControl.psc').read_text(encoding='utf-8-sig')
        head,body = translate('ReadOptions','updateOrders=False',source).split('\n',1)
        exec(head+'\n    global flatOptions,options,revision\n'+body,env)
        env['ReadOptions']()
        self.assertEqual(90,env['options'][76])
        env['ReadOptions']()
        calls.Snapshot.assert_called_once_with(self.player,False)
        self.assertTrue(self.api.Write(76,20))
        env['ReadOptions']()
        self.assertEqual(20,env['options'][76])
        self.assertEqual(2,calls.Snapshot.call_count)
        calls.PrepareScaling.assert_called_once_with(self.player)

    def test_preview_uses_each_player_base_and_matching_rates(self):
        self.upgrade()
        self.seed(sprayDamage=0, sprayHeal=2, lanceDamage=15, lanceHeal=0,
                  sprayCharacterPower=25, sprayMaidBonus=15, blastCharacterPower=55, blastMaidBonus=30)
        self.power.side_effect = [0,5.175,26.65,0,0]
        self.assertEqual([0,5.175,26.65,0],self.api.Preview(self.player))
        self.assertEqual(0,self.api.Power(self.player))
        self.assertEqual([(11,10,base,rate,bonus) for base,rate,bonus in
                          [(0,25,15),(2,25,15),(15,55,30),(0,55,30),(0,25,15)]],
                         [call.args for call in self.power.call_args_list])

    def test_upgrade_keeps_explicit_settings(self):
        self.seed(npcCap=100, npcBlastCharacterBonus=0, npcSprayCost=3, npcMilk=2,
                  npcSprayDelay=23, npcSprayVariation=0, combatLimit=9)
        self.store.SetIntValue(None,'MMESpray.Strip',2)
        self.upgrade()
        self.upgrade()
        self.assertEqual(2, self.api.ArmorMode())
        self.assertEqual([23,0,9,20,20,0,3], [self.api.Read(i) for i in (50,51,56,73,78,80,82)])
        self.assertTrue(self.api.Write(22,1))
        self.assertEqual((10,10), (self.api.Read(73),self.api.Read(82)))

    def test_bounds_and_cast_scope(self):
        self.upgrade()
        self.assertEqual(92, self.api.Count())
        for i,key,default,lo,hi,step in (
                (56,'combatLimit',6,1,20,1),(89,'ammoMode',3,0,4,1),(90,'milkBudget',25,0,100,5),
                (91,'npcJetInterval',2,1,8,1)):
            self.assertEqual(key, self.api.Key(i))
            self.assertEqual(default, self.api.Read(i))
            for value in range(lo-1,hi+2):
                valid = lo <= value <= hi and (value-lo) % step == 0
                before = self.api.Read(i)
                self.assertEqual(valid, self.api.Write(i,value))
                self.assertEqual(value if valid else before, self.api.Read(i))
        npc = self.api.Snapshot(self.player,True)
        player = self.api.Snapshot(self.player,False)
        self.assertEqual((20,4,100,8), (npc[56],npc[89],npc[90],npc[91]))
        self.assertEqual((0,0,0,0), (player[56],player[89],player[90],player[91]))
        self.assertEqual((2500,2500), (player[88],npc[88]))

    def sliders(self):
        self.upgrade()
        slider = Mock()
        env = dict(MMESpraySettings=self.api, Math=SimpleNamespace(Floor=math.floor),
                   SetSliderDialogStartValue=slider.start, SetSliderDialogDefaultValue=slider.default,
                   SetSliderDialogRange=slider.range, SetSliderDialogInterval=slider.step,
                   ForcePageReset=slider.reset, Game=self.api.Game, true=True,
                   sprayIDs=list(range(500,592)), sprayPage=True, Pages={5:'Magic'}, CurrentPage='Magic',
                   SetSliderOptionValue=slider.value, SetTextOptionValueST=slider.text, MilkEstimate=str)
        exec(translate('ChangeMilkSetting','si,amount',self.menu),env)
        for name,args in [('SliderOpen','si'),('SliderAccept','si,value'),('Default','si')]:
            event = self.menu.split('Event OnOption'+name+'(',1)[1].split('EndEvent',1)[0]
            body = event.split('If si >= 0',1)[1].split('Return',1)[0]
            source = 'Function Test()\n'+body+'\nEndFunction'
            exec(translate('Test',args,source),env)
            env[name] = env['Test']
        return slider,env

    def test_shot_interval_round_trip(self):
        slider,env = self.sliders()
        for ticks in range(1,9):
            seconds = ticks * .25
            env['SliderAccept'](91,seconds)
            self.assertEqual(ticks,self.api.Read(91))
            env['SliderOpen'](91)
            slider.start.assert_called_with(seconds)
            slider.default.assert_called_with(.5)
            slider.range.assert_called_with(.25,2.)
            slider.step.assert_called_with(.25)

    def test_power_and_maid_slider_units(self):
        slider,env = self.sliders()
        for slot,default in enumerate((40,50,70,50,20,50,35,50),74):
            divisor = 10 if slot % 2 else 100
            for stored in range(0,201,5):
                amount = stored / divisor
                env['SliderAccept'](slot,amount)
                self.assertEqual(stored,self.api.Read(slot))
                env['SliderOpen'](slot)
                self.assertAlmostEqual(amount,slider.start.call_args.args[0])
                self.assertAlmostEqual(default / divisor,slider.default.call_args.args[0])
                slider.range.assert_called_with(0,200 / divisor)
                slider.step.assert_called_with(5 / divisor)

    def test_scaling_accept_and_reset_update_only_affected_rows(self):
        slider,env = self.sliders()
        changes = {34:[0],35:[1],40:[2],41:[3],74:[0,1],75:[0,1],76:[2,3],77:[2,3]}
        self.api.Preview = Mock(return_value=['a','b','c','d'])
        for i in (34,35,40,41,47,72,*range(74,82)):
            divisor,fmt = (1,'{0}') if i < 74 else (10,'{1}%') if i % 2 else (100,'{2}')
            for event,args,stored in [('SliderAccept',(i,0),0),('Default',(i,),self.api.Initial(i))]:
                slider.reset_mock()
                self.api.Preview.reset_mock()
                env[event](*args)
                self.assertEqual(stored,self.api.Read(i))
                slider.reset.assert_not_called()
                self.assertEqual(int(i in changes),self.api.Preview.call_count)
                self.assertEqual([('abcd'[k],True,f'MilkEstimate{k}') for k in changes.get(i,[])],
                                 [call.args for call in slider.text.call_args_list])
                self.assertEqual('value',slider.method_calls[-1][0])
                slider.value.assert_called_once()
                option,value,format_string = slider.value.call_args.args
                self.assertEqual((500+i,fmt),(option,format_string))
                self.assertAlmostEqual(stored/divisor,value)

    def test_invalid_or_inactive_sliders_skip_updates_and_other_options_still_rebuild(self):
        slider,env = self.sliders()
        env['SliderAccept'](74,.04)
        self.assertEqual(40,self.api.Read(74))
        env['sprayPage'] = False
        env['Default'](34)
        env.update(sprayPage=True,CurrentPage='Other')
        env['SliderAccept'](78,.25)
        self.assertEqual([],slider.method_calls)
        env['CurrentPage'] = 'Magic'
        env['SliderAccept'](91,.5)
        env['Default'](90)
        self.assertEqual(2,slider.reset.call_count)

    def test_mcp_setting_keys_scopes_and_separate_save_units(self):
        self.upgrade()
        keys = self.api.Setting().split()
        for slot,prefix in enumerate(('spray','blast','npcSpray','npcBlast')):
            scope = 'NPC' if prefix.startswith('npc') else 'Player'
            self.assertNotIn(prefix+'CharacterBonus',keys)
            for offset,suffix in enumerate(('CharacterPower','MaidBonus')):
                name = SettingName(prefix+suffix)
                i = 74 + slot * 2 + offset
                self.assertIn(name,keys)
                self.assertEqual(name,self.api.Key(i))
                for value in (0,5,200,75 + (i-74) * 5):
                    result = self.api.Setting(name,value)
                    self.assertIn(f'{name}={value} [{scope}]',result)
                    self.assertIn('5 = 0.5%' if offset else '5 = 0.05',result)
                    self.assertIn('Range 0-200, step 5',result)
                    self.assertEqual(result,self.api.Setting(name))
                for invalid in (-5,4,201,205):
                    self.assertEqual('Invalid value',self.api.Setting(name,invalid))
                self.assertEqual(value,self.api.Read(i))
        for npc in (False,True):
            self.assertEqual(list(range(75,115,5)), self.api.Snapshot(self.player,npc)[74:82])

    def test_localization(self):
        labels = ('Ammo Mode','Milk Budget','Conservative','Progressive','Ammo Only','Budget Only','Unlimited',
                  'Shot Interval','{2} seconds','Power per Character Level')
        translations = json.loads((HERE/'translations.json').read_text(encoding='utf-8'))
        for col,lang in enumerate(('ru','zh-CN','ko')):
            strings = json.loads((self.locales/(lang+'.json')).read_text(encoding='utf-8'))['strings']
            # Milk Aid shares this label with the core language pack.
            self.assertTrue(strings['Milk Maid Level Bonus'])
            for key in labels:
                self.assertEqual(translations[key][col], strings[key], (key,lang))


class CombatBudget(unittest.TestCase):
    def setUp(self):
        store = Memory()
        store.AdjustFloatValue = store.AdjustIntValue
        store.UnsetIntValue = store.UnsetFloatValue
        self.native = Mock(return_value=3)
        self.env = dict(owner='maid', true=True, false=False, logging=False, sillyFight=False,
                        inFight=True, used=0, graceUntil=0., playful=False,
                        options={3:5,56:6,89:1,90:25}, StorageUtil=store, HasReserve=lambda:False,
                        MMEState=SimpleNamespace(Capacity=Mock(return_value=24.)),
                        MMESprayRoster=SimpleNamespace(Ammo=lambda actor:True),
                        MMEExtensionsNative=SimpleNamespace(MilkVolleyLimit=self.native))
        source = (HERE/'MMESprayControl.psc').read_text(encoding='utf-8-sig')
        for name,args in [('ClearBudget',''),('CaptureBudget',''),('RecordCost','amount'),
                          ('CountCast','kind,count=1,rapid=False'),('ShotsAllowed','cost'),('PlanStream','price,exempt,aid')]:
            code = translate(name,args,source)
            code = code.replace('):\n','):\n    global fightCapacity,fightSpent,used,streamLimit\n',1)
            exec(code,self.env)
        self.env['CaptureBudget']()

    def test_discounted_volley_persists_across_combat_flicker(self):
        self.env['CountCast']('Lance',4)
        self.env['RecordCost'](.5)
        self.env.update(inFight=False,graceUntil=4.,used=0)
        self.assertEqual(3,self.env['ShotsAllowed'](.125))
        self.native.assert_called_once_with(1,6,4,5.5,.125,True)
        self.env['MMEState'].Capacity.return_value = 26.
        self.env['CaptureBudget']()
        self.assertEqual((24.,.5),(self.env['fightCapacity'],self.env['fightSpent']))
        self.env['ClearBudget']()
        self.env['CaptureBudget']()
        self.assertEqual((26.,0.),(self.env['fightCapacity'],self.env['fightSpent']))
        self.env['ShotsAllowed'](.5)
        self.native.assert_called_with(1,6,0,6.5,.5,True)

    def test_free_volley_receipt_after_mode_switch(self):
        self.env['CountCast']('Lance',7,True)
        self.assertEqual(0,self.env['used'])

    def test_progressive_uses_current_budget_after_last_cast(self):
        stream = self.env['PlanStream']
        self.env['RecordCost'](5.75)
        self.env['CountCast']('Lance',5)
        self.assertTrue(stream(1.,False,False))
        self.assertEqual(-1.,self.env['streamLimit'])
        self.env['CountCast']('Aid')
        self.assertTrue(stream(1.,False,False))
        self.assertEqual(.25,self.env['streamLimit'])
        self.env['RecordCost'](.25)
        self.assertFalse(stream(1.,False,False))
        self.assertTrue(stream(0.,False,False))
        self.assertTrue(stream(1.,True,False))

    def test_disabled_budget_and_maid_override(self):
        self.env['options'][90] = 0
        for mode in range(5):
            self.env['options'][89] = mode
            self.assertTrue(self.env['PlanStream'](1.,False,False))
            self.assertEqual(-1.,self.env['streamLimit'])
        self.env['options'][90] = 25
        self.env['options'][89] = 0
        self.env['RecordCost'](6.)
        self.assertFalse(self.env['PlanStream'](1.,False,False))
        self.env['MMESprayRoster'].Ammo = lambda actor:False
        self.assertEqual(6,self.env['ShotsAllowed'](.5))
        self.assertTrue(self.env['PlanStream'](1.,False,False))
        self.env['CountCast']('Spray')
        self.env['RecordCost'](1.)
        self.assertEqual(6.,self.env['fightSpent'])
        self.assertEqual(0,self.env['used'])
        self.native.assert_not_called()


if __name__ == '__main__':
    unittest.main()
