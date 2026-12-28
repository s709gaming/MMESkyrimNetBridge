"""Exercise player hand resolution and the facts sent to SkyrimNet."""
from pathlib import Path
from types import SimpleNamespace
import unittest

from test_tentacle_tiers import translate


def actor(name):
    return SimpleNamespace(GetDisplayName=lambda: name, IsChild=lambda: False, IsDead=lambda: False)


class CastPower(unittest.TestCase):
    """Run each cast's power calculation with distinct rates and a recording native stub."""
    @classmethod
    def setUpClass(cls):
        script = Path(__file__).with_name('spray-test').joinpath('MMESprayControl.psc').read_text()
        cls.code = {}
        for name,start,end,result in (
                ('BeginFlow','Int maid = StorageUtil.', 'milkCost = requiredMilk', 'power,healPower'),
                ('FireLance','Int maidLevel = StorageUtil.', 'If cost > 0', 'burstHarm,burstAid'),
                ('FireVolley','Int level = StorageUtil.', 'Float reach = 0', 'damage,0')):
            body = script.split('Function '+name+'(',1)[1].split('EndFunction',1)[0]
            block = body[body.index(start):].split(end,1)[0].replace(' as Int','')
            source = f'Function Cast()\n{block}\nReturn {result}\nEndFunction'
            cls.code[name] = translate('Cast','options,playerCast,npc',source)

    def cast(self, name, npc, bases, expected):
        calls = []
        def native(level, maid, base, power, bonus):
            calls.append((level,maid,base,power,bonus))
            return 100 + len(calls) if base else 0

        owner = SimpleNamespace(GetLevel=lambda:37)
        def read(actor, key, default):
            self.assertIs(actor,owner)
            self.assertEqual(key,'MME.MilkMaid.Level')
            return 9

        env = dict(owner=owner, StorageUtil=SimpleNamespace(GetFloatValue=read),
                   MMEState=SimpleNamespace(Capacity=lambda _:10),
                   MMEExtensionsNative=SimpleNamespace(MilkSpellPower=native))
        exec(self.code[name],env)
        options = [0]*92
        options[74:82] = [40,5,70,10,20,15,35,20]
        for slot,value in bases.items():
            options[slot] = value
        result = env['Cast'](options,not npc,npc)
        self.assertEqual(calls,[(37,9,*args) for args in expected])
        return result

    def test_player_channels_scale_their_own_bases_once(self):
        for name,slot,rate,bonus in [('BeginFlow',34,40,5), ('FireLance',40,70,10)]:
            for harm,aid in ((3,10),(10,3),(0,8),(8,0),(8,8),(0,0)):
                with self.subTest(name=name,harm=harm,aid=aid):
                    calls = [(harm,rate,bonus)]
                    if aid != harm:
                        calls.append((aid,rate,bonus))
                    result = self.cast(name,False,{slot:harm,slot+1:aid},calls)
                    self.assertEqual(result,(101 if harm else 0,100+len(calls) if aid else 0))

    def test_npc_damage_uses_only_npc_values_and_leaves_aid_separate(self):
        self.assertEqual(self.cast('BeginFlow',True,{72:7},[(7,20,15)]),(101,0))
        for name in ('FireLance','FireVolley'):
            self.assertEqual(self.cast(name,True,{47:12},[(12,35,20)]),(101,0))


class PlayerHands(unittest.TestCase):
    def setUp(self):
        self.rays = {2: 'A', 3: 'B'}
        self.hits = []
        self.frames = []
        self.cancelled = []
        native = SimpleNamespace(TakeSprayHit=lambda ticket, _: self.rays.get(ticket),
                                 CancelSprayFrame=self.cancelled.append,
                                 GetMovementSlapSession=lambda: 11)
        self.state = ns = dict(MMEExtensionsNative=native, owner='player', castSession=11,
                               options=[0, 100], logging=False, active=True, generation=1,
                               playerStream=7, showTicket=0, ending=False, switching=False,
                               assisting=False, patchLife=0, healingTarget=None,
                               BeginFlow=lambda: ns.update(active=True),
                               StopFlow=lambda: ns.update(active=False),
                               Spend=self.spend, Hit=lambda *args: self.hits.append(args))
        script = (Path(__file__).parent / 'spray-test/MMESprayControl.psc').read_text()
        exec(translate('ResolveHands', 'frame, seconds, cycle=1', script), ns)
        # The controller stores the serial across events on its active effect.
        method = translate('ApplyPlayerFrame', 'frame', script)
        exec(method.replace('    serial =', '    global playerStream\n    serial =', 1), ns)
        self.resolve = ns['ResolveHands']
        self.apply = ns['ApplyPlayerFrame']

    def spend(self, seconds, finished, frame):
        self.frames.append((frame[0], seconds, finished))
        if seconds:
            self.resolve(frame, seconds)
        if finished:
            self.state['active'] = False

    def test_cost_shares_and_same_target(self):
        self.resolve([7, 750, 250, 3, 2, 3, 0], .5)
        self.assertEqual(self.hits, [('A', .375, 1), ('B', .125, 2)])
        self.hits.clear()
        self.rays[3] = 'A'
        self.resolve([7, 750, 250, 3, 2, 3, 0], .5)
        self.assertEqual(self.hits, [('A', .5, 3)])

    def test_miss_does_not_transfer_power(self):
        self.resolve([7, 250, 250, 3, 0, 3, 0], .5)
        self.assertEqual(self.hits, [('B', .25, 2)])

    def test_release_during_other_stream(self):
        self.apply([7, 125, 125, 2, 2, 3, 5])
        self.apply([7, 0, 125, 0, 0, 3, 0])
        self.assertEqual(self.hits, [('A', .125, 1), ('B', .125, 2), ('B', .125, 2)])

    def test_replaced_channel_or_idle_hand(self):
        self.resolve([7, 250, 250, 3, 2, 3, 0], .5, cycle=0)
        self.resolve([6, 250, 250, 3, 2, 3, 0], .5)
        self.assertFalse(self.hits)
        self.resolve([7, 250, 0, 1, 2, 0, 0], .25)
        self.resolve([7, 0, 250, 2, 0, 3, 0], .25)
        self.assertEqual(self.hits, [('A', .25, 1), ('B', .25, 2)])

    def test_two_taps_already_released_before_script_runs(self):
        for frame in [[7, 125, 0, 0, 2, 0, 320], [8, 0, 0, 2, 0, 0, 230],
                      [8, 0, 75, 0, 0, 3, 155], [9, 0, 0, 1, 0, 0, 82],
                      [9, 50, 0, 0, 2, 0, 32]]:
            self.apply(frame)
        self.assertEqual(self.frames, [(7, .125, True), (8, .075, True), (9, .050, True)])
        self.assertEqual(self.hits, [('A', .125, 1), ('B', .075, 2), ('A', .050, 1)])
        self.assertFalse(self.state['active'])
        self.assertFalse(self.cancelled)

    def test_stale_frames_and_paid_show_never_open_new_stream(self):
        self.apply([7, 0, 0, 0, 0, 0, 2001])
        self.apply([8, 0, 0, 0, 0, 0, 2000])
        self.apply([9, 125, 0, 0, 2, 0, 100])
        self.state['showTicket'] = 99
        self.apply([10, 0, 0, 3, 0, 0, 0])
        self.assertEqual(self.cancelled, [8, 9, 10])
        self.assertEqual(self.frames, [(7, 0, True)])
        self.assertFalse(self.hits)
        self.assertFalse(self.state['active'])


class MixedCasting(unittest.TestCase):
    def setUp(self):
        self.events = []
        self.state = ns = dict(
            owner='player', bolt='Jet', Game=SimpleNamespace(GetPlayer=lambda: 'player'),
            MMEExtensionsNative=SimpleNamespace(GetMovementSlapSession=lambda: 7,
                                               StopMilkHand=self.events.append),
            Sound=SimpleNamespace(StopInstance=self.events.append),
            InterruptFlow=lambda: self.events.append('interrupt'),
            StopFlow=lambda: self.events.append('stop'),
            active=True, blockedPress=True, logging=False, true=True, false=False,
            blastLoop=42, blastEnd=12.0, ClearBlastContext=lambda: None)
        source = Path(__file__).with_name('spray-test').joinpath('MMESprayControl.psc').read_text()
        for name, args, field in [('Block', 'body, reasonCode', 'blockedPress'),
                                  ('StopBlast', 'session, endSound, instance', 'blastLoop')]:
            head, body = translate(name, args, source).split('\n', 1)
            exec(f'{head}\n    global {field}\n{body}', ns)

    def test_armor_block_closes_active_other_hand(self):
        self.state['Block']('locked', 5)
        self.assertEqual(self.events, ['interrupt', 'Jet', 'stop'])
        self.state['active'] = False
        self.events.clear()
        self.state['Block']('locked', 5)
        self.assertEqual(self.events, ['interrupt', 'Jet'])

    def test_delayed_audio_tail_cannot_silence_new_cast(self):
        stop = self.state['StopBlast']
        stop(6, 12.0, 42)
        stop(7, 11.0, 42)
        stop(7, 12.0, 41)
        self.assertFalse(self.events)
        stop(7, 12.0, 42)
        stop(7, 12.0, 42)
        self.assertEqual(self.events, [42])
        self.assertEqual(self.state['blastLoop'], -1)


class ConfirmedContacts(unittest.TestCase):
    """Run the controller's hit routing against recorded native-style HP snapshots."""
    def setUp(self):
        self.events = []
        self.data = {}
        self.target = actor("Lydia")
        self.target.HasKeyword = lambda _: True
        self.source = actor("Ada")
        self.shot = 0
        key = lambda who, field: (who.GetDisplayName(), field)
        storage = SimpleNamespace(
            SetIntValue=lambda a, k, v: self.data.__setitem__(key(a,k), v),
            GetIntValue=lambda a, k: self.data.get(key(a,k), 0),
            UnsetIntValue=lambda a, k: self.data.pop(key(a,k), None),
            AdjustIntValue=lambda *_: self.next_shot())
        self.ns = ns = dict(
            owner=self.source, person='person', active=True, firing=True, ending=False,
            false=False, true=True, turn=7, generation=1, castSession=4,
            mending=False, aim=None, playful=False, assisting=False,
            options=[0] * 88, logging=False, notify=False, healingTarget=None,
            patchLife=0, healPower=1, power=1, xpLeft=0, fearChecked=False, fleeing=None,
            targets=SimpleNamespace(Find=lambda _: 0), casts=[0], outcomes=[0], retryAt=[0],
            reactAt=[0], blastTicket=0, StorageUtil=storage,
            Utility=SimpleNamespace(GetCurrentRealTime=lambda: 3),
            Game=SimpleNamespace(GetPlayer=lambda: self.source, GetModByName=lambda _: 1),
            JsonUtil=SimpleNamespace(GetIntValue=lambda *_: 1),
            MMEExtensionsNative=SimpleNamespace(PlayerMilkHit=lambda *_: self.impact),
            MMEAlertsSkyrimNet=SimpleNamespace(SprayOutcome=self.on_outcome),
            Notice=lambda *_: "", Glow=lambda *_: None, React=lambda *_: None,
            ClaimReply=lambda *_: True)
        ns['options'][15] = ns['options'][30] = 1
        script = Path(__file__).with_name('spray-test').joinpath('MMESprayControl.psc').read_text()
        for name, args in [
            ('Hit', 'target, delta, hands'), ('ClearBlastContext', ''),
            ('BlastOutcome', 'target, resultCode, hands, now'),
            ('UpdateContact', 'target, slot, ticket, outcome, now, hands, reaction=""'),
            ('Publish', 'target, ticket, resultCode, now, reaction="", hands=0, silent=False')
        ]:
            head, body = translate(name, args, script).split('\n', 1)
            # The translator does not initialize bool, string or array locals.
            body = body.replace('    resolved\n', '    resolved = None\n')
            body = body.replace('    foe\n', '    foe = False\n')
            body = body.replace('    friendlyLine\n', '    friendlyLine = ""\n')
            exec(f'{head}\n    global blastTicket, fleeing, fearChecked\n{body}', ns)

    def on_outcome(self, source, target, result, speak, *_):
        self.events.append((result, bool(speak)))

    def next_shot(self):
        self.shot += 1
        return self.shot

    def stream(self, role, before, after):
        self.impact = [role, before, after, 1]
        self.ns['Hit'](self.target, .25, 1)

    def test_playful_to_heal_once_then_full(self):
        notices = []
        self.ns.update(notify=True, noticeAt=0, Notice=lambda _,code,*args: notices.append(code))
        self.stream(1, 100, 100)
        self.stream(1, 99, 100)
        self.stream(1, 100, 100)
        self.assertEqual(notices, [1, 2])
        self.assertEqual(self.events, [(1, True), (4, False)])
        self.assertEqual(self.data['Lydia','MME.Spray.Result'], 4)

    def test_contact_to_heal_with_narration_off(self):
        self.ns['options'][15] = 0
        self.stream(2, 100, 100)
        self.stream(2, 100, 100)
        self.stream(2, 92, 93)
        self.stream(2, 93, 94)
        self.assertEqual(self.events, [(0, False), (2, False)])

    def test_hostility_clears_a_heal_even_if_resisted(self):
        self.stream(1, 91, 92)
        self.stream(3, 92, 92)
        self.stream(3, 92, 92)
        self.stream(3, 92, 91)
        self.assertEqual(self.events, [(4, True), (0, False), (3, False)])
        self.assertEqual(self.data['Lydia','MME.Spray.Result'], 3)

    def test_combat_contact_before_heal_does_not_consume_voice(self):
        self.stream(2, 100, 100)
        self.stream(2, 90, 91)
        self.stream(2, 91, 92)
        self.assertEqual(self.events, [(0, False), (2, True)])

    def test_disabled_damage_clears_friendly_once(self):
        self.ns['power'] = 0
        self.stream(1, 99, 100)
        self.stream(3, 100, 100)
        self.stream(3, 100, 100)
        self.assertEqual(self.events, [(4, True), (0, False)])
        self.assertEqual(self.data['Lydia','MME.Spray.Result'], 0)

    def test_initial_neutral_contact_can_still_report_hostility(self):
        self.stream(2, 100, 100)
        self.stream(3, 100, 90)
        self.stream(3, 90, 80)
        self.assertEqual(self.events, [(0, False), (3, True)])

    def test_hostile_to_friendly_and_new_cast(self):
        self.stream(3, 92, 90)
        self.stream(1, 90, 91)
        self.ns.update(turn=8, generation=2)
        self.stream(1, 100, 100)
        self.assertEqual(self.events, [(3, True), (4, False), (1, True)])

    def test_non_person_and_disconnected(self):
        self.target.HasKeyword = lambda _: False
        self.stream(1, 99, 100)
        self.target.HasKeyword = lambda _: True
        self.ns.update(turn=0, generation=2)
        self.stream(1, 100, 100)
        self.assertFalse(self.events)
        self.assertFalse(self.data)

    def test_delayed_cleanup_leaves_newer_blast_intact(self):
        self.ns['BlastOutcome'](self.target, 1, 1, 1)
        self.data['Ada','MME.Blast.Active'] = 99
        self.ns['ClearBlastContext']()
        self.assertEqual(self.data['Ada','MME.Blast.Active'], 99)

    def test_blast_does_not_reuse_spray_or_expired_targets(self):
        fire = self.ns['BlastOutcome']
        self.stream(1, 100, 100)
        fire(self.target, 4, 1, 1)
        other = actor("Saadia")
        other.HasKeyword = lambda _: True
        fire(other, 1, 2, 1)
        shot = self.data['Ada','MME.Blast.Active']
        self.assertEqual(self.data['Lydia','MME.Spray.Result'], 1)
        self.assertEqual(self.data['Lydia','MME.Blast.Result'], 4)
        for name in ('Lydia','Saadia'):
            self.assertEqual(self.data[name,'MME.Blast.Cast'], shot)
        self.ns['ClearBlastContext']()
        self.assertNotIn(('Ada','MME.Blast.Active'), self.data)
        fire(self.target, 3, 1, 2)
        self.assertNotIn(('Ada','MME.Blast.Active'), self.data)
        fire(other, 2, 2, 3)
        self.assertNotEqual(self.data['Ada','MME.Blast.Active'], shot)


class MilkMagicFacts(unittest.TestCase):
    def setUp(self):
        self.player, self.maid, self.target = actor('Ada'), actor('Lydia'), actor('Saadia')
        self.sent = []
        namespace = dict(Game=SimpleNamespace(GetPlayer=lambda: self.player),
                         JsonUtil=SimpleNamespace(GetIntValue=lambda *_: 1),
                         IsAvailable=lambda: True, IsExtensionsEnabled=lambda: True,
                         MilkFact=lambda *event: self.sent.append(event),
                         TryMilkReply=lambda *event: self.sent.append(event) or True)
        source = Path(__file__).with_name('spray-test').joinpath('outcome.inc').read_text()
        exec(translate('SprayOutcome', 'caster, recipient, resultCode, speak, kind, reaction, hands', source), namespace)
        self.outcome = namespace['SprayOutcome']

    def fact(self, caster, kind, result, hands, speak=False):
        self.sent.clear()
        self.outcome(caster, self.target, result, speak, kind, '', hands)
        self.assertEqual(len(self.sent), 1)
        source, target, text, _ = self.sent[0]
        self.assertEqual((source, target), (caster, self.target))
        return text

    def test_neutral_contact_does_not_invent_a_result(self):
        for kind in (0, 1):
            for hands in (1, 2, 3):
                fact = self.fact(self.player, kind, 0, hands)
                self.assertIn("Saadia.", fact)
                self.assertNotRegex(fact, r" hit|heal|playful|blame|attack")

    def test_player_sides(self):
        for hands, side in [(1, 'left'), (2, 'right')]:
            for kind, jet in [(0, 'A jet'), (1, 'A high-pressure burst')]:
                start = f'Ada squeezes her {side} breast. {jet} of milk'
                self.assertEqual(self.fact(self.player, kind, 3, hands, True), start + ' blasts Saadia.')
                self.assertEqual(self.fact(self.player, kind, 4, hands),
                                 start + " heals Saadia's wounds. The healing is deliberate and welcome.")
                self.assertEqual(self.fact(self.player, kind, 1, hands),
                                 start + " catches Saadia in a playful splash. Both enjoy the friendly mischief.")
                self.assertIn(f'squeezed her {side} breast and dealt the killing blow', self.fact(self.player, kind, 10, hands))

    def test_two_hits_and_unknown_side(self):
        for kind, jet in [(0, 'Twin jets'), (1, 'Twin high-pressure bursts')]:
            self.assertEqual(self.fact(self.player, kind, 3, 3), f'Ada squeezes her breasts. {jet} of milk blast Saadia.')
            self.assertNotIn('Twin', self.fact(self.player, kind, 3, 0))

    def test_npc_and_show_keep_their_original_poses(self):
        for hands in range(4):
            self.assertEqual(self.fact(self.maid, 0, 3, hands), 'Lydia squeezes her breasts. Twin jets of milk blast Saadia.')
            self.assertEqual(self.fact(self.maid, 1, 3, hands), 'Lydia squeezes her breasts. A high-pressure burst of milk blasts Saadia.')
            self.assertIn("A burst of breast milk heals Saadia's wounds.", self.fact(self.maid, 3, 4, hands))
            for caster in (self.maid, self.player):
                self.assertIn('Twin jets of milk playfully splash Saadia during the requested Milk Show.',
                              self.fact(caster, 4, 6, hands))


if __name__ == '__main__':
    unittest.main()
