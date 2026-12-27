"""Exercise player hand resolution and the facts sent to SkyrimNet."""
from pathlib import Path
from types import SimpleNamespace
import unittest

from test_tentacle_tiers import translate


def actor(name):
    return SimpleNamespace(GetDisplayName=lambda: name, IsChild=lambda: False, IsDead=lambda: False)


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
            owner='player', bolt='Blast', Game=SimpleNamespace(GetPlayer=lambda: 'player'),
            MMEExtensionsNative=SimpleNamespace(GetMovementSlapSession=lambda: 7,
                                               StopMilkHand=self.events.append),
            Sound=SimpleNamespace(StopInstance=self.events.append),
            InterruptFlow=lambda: self.events.append('interrupt'),
            StopFlow=lambda: self.events.append('stop'),
            active=True, blockedPress=True, logging=False, true=True, false=False,
            blastLoop=42, blastEnd=12.0)
        source = Path(__file__).with_name('spray-test').joinpath('MMESprayControl.psc').read_text()
        for name, args, field in [('Block', 'body, reasonCode', 'blockedPress'),
                                  ('StopBlast', 'session, endSound, instance', 'blastLoop')]:
            head, body = translate(name, args, source).split('\n', 1)
            exec(f'{head}\n    global {field}\n{body}', ns)

    def test_armor_block_closes_active_other_hand(self):
        self.state['Block']('locked', 5)
        self.assertEqual(self.events, ['interrupt', 'Blast', 'stop'])
        self.state['active'] = False
        self.events.clear()
        self.state['Block']('locked', 5)
        self.assertEqual(self.events, ['interrupt', 'Blast'])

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

    def test_player_sides(self):
        for hands, side in [(1, 'left'), (2, 'right')]:
            for kind, jet in [(0, 'A jet'), (1, 'A high-pressure burst')]:
                start = f'Ada squeezes her {side} breast. {jet} of milk'
                self.assertEqual(self.fact(self.player, kind, 3, hands, True), start + ' blasts Saadia.')
                self.assertEqual(self.fact(self.player, kind, 4, hands), start + " heals Saadia's wounds.")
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
