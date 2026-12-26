"""Exercise player hand resolution and the facts sent to SkyrimNet."""
from pathlib import Path
from types import SimpleNamespace
import unittest

from test_tentacle_tiers import translate


def actor(name):
    return SimpleNamespace(GetDisplayName=lambda: name, IsChild=lambda: False, IsDead=lambda: False)


class PlayerHands(unittest.TestCase):
    def setUp(self):
        self.casting = 3
        self.rays = {0: None, 1: 'A', 2: 'B'}
        self.hits = []
        self.native = SimpleNamespace(SprayHands=lambda *_: self.casting,
                                      ProbeSprayHand=lambda side, *_: side)
        namespace = dict(MMEExtensionsNative=self.native, owner='player', spray='spray',
                         options=[0, 100], logging=False, active=True, generation=1,
                         MMESprayAssist=SimpleNamespace(Resolve=self.rays.get),
                         healingTarget=None, Hit=lambda *args: self.hits.append(args))
        script = (Path(__file__).parent / 'spray-test/MMESprayControl.psc').read_text()
        params = 'handSeconds, seconds, finished=False, cycle=1, previousHit=None, previousRightHit=None'
        exec(translate('ResolveHands', params, script), namespace)
        self.resolve = namespace['ResolveHands']

    def test_cost_shares_and_same_target(self):
        self.resolve([.75, .25], .5)
        self.assertEqual(self.hits, [('A', .375, 1), ('B', .125, 2)])
        self.hits.clear()
        self.rays[2] = 'A'
        self.resolve([.75, .25], .5)
        self.assertEqual(self.hits, [('A', .5, 3)])

    def test_miss_does_not_transfer_power(self):
        self.rays[1] = None
        self.resolve([.25, .25], .5)
        self.assertEqual(self.hits, [('B', .25, 2)])

    def test_release_during_other_stream(self):
        self.casting = 2
        self.resolve([.125, .25], .375, previousHit='someone else')
        self.assertEqual(self.hits, [('B', .25, 2)])
        self.hits.clear()
        self.resolve([.125, .25], .375, True, previousHit='A', previousRightHit='someone else')
        self.assertEqual(self.hits, [('A', .125, 1)])

    def test_replaced_channel_or_idle_hand(self):
        self.resolve([.25, .25], .5, cycle=0)
        self.assertFalse(self.hits)
        self.resolve([.25, 0], .25)
        self.resolve([0, .25], .25)
        self.assertEqual(self.hits, [('A', .25, 1), ('B', .25, 2)])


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
