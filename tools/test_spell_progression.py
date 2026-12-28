"""Exercise the shipped spell billing and level checks against fake MME storage."""
from pathlib import Path
import re
from types import SimpleNamespace as NS
import unittest

from test_tentacle_tiers import Memory, translate


SCRIPT = (Path(__file__).parent / 'spray-test/MMESprayControl.psc').read_text()
LEVEL = 'MME.MilkMaid.Level'
MILK = 'MME.MilkMaid.MilkCount'
MAXIMUM = 'MME.MilkMaid.MilkMaximum'
POINTS = 'MME.MilkMaid.TimesMilked'


def body(name):
    return SCRIPT.split('Function ' + name + '(', 1)[1].split('EndFunction', 1)[0]


class MilkStore(Memory):
    def SetFloatValue(self, who, key, value):
        super().SetFloatValue(who, key, value)
        return value

    AdjustFloatValue = Memory.AdjustIntValue
    UnsetIntValue = Memory.UnsetFloatValue


def storage_hooks(env):
    # Exercise the real storage overrides, including the level-up clamp.
    path = Path(__file__).parents[1] / 'Source/MMECompatibilityOverrides/MME_Storage.psc'
    source = path.read_text(encoding='utf-8-sig')
    source = source.replace('MMELog.MasterDiagnostic(', 'Trace(')
    for word in ('Function', 'EndFunction', 'Float', 'If', 'ElseIf', 'Else', 'EndIf', 'Return'):
        source = re.sub(r'\b' + word.lower() + r'\b', word, source)
    for name, args in (
        ('initializeActor', 'Level=0, MilkCnt=0'), ('deregisterActor', ''),
        ('setMilkCurrent', 'Value, enforceMaxValue'), ('changeMilkCurrent', 'Delta, enforceMaxValue'),
        ('getMilkCurrent', ''), ('updateMilkCurrent', ''), ('getMilkMaximum', ''),
        ('setMaidLevel', 'Value'), ('updateMilkMaximum', ''),
        ('applyMilkLimit', 'MilkCur, MilkMax, changed'),
    ):
        exec(translate(name, 'akActor, ' + args, source), env)


class SpellProgression(unittest.TestCase):
    def setUp(self):
        self.store = MilkStore()
        self.q = NS(MaidLvlCap=True, MilkLvlCap=10, TimesMilkedMult=50)
        self.writes = []
        self.meter = []
        self.alarms = []
        self.lactacid = 0
        self.checks = 0
        self.role = 'maid'
        self.env = dict(owner='player', logging=False, false=False, true=True,
                        billedMilk=0, nextMaidPoint=0, progressionAlarm=False,
                        StorageUtil=self.store, MMEState=NS(Milk=self.controller, Role=lambda a,q: self.role),
                        MMEExtensionsNative=NS(MilkBarChanged=self.notify),
                        MMELog=NS(Alarm=self.alarms.append),
                        MME_Storage=NS(getMaidLevel=lambda a: self.get(LEVEL, a),
                                       setMaidLevel=self.level_up,
                                       getLactacidCurrent=lambda a: self.lactacid))
        exec(translate('LevelsEarned', 'points,level,scale,cap,ready', SCRIPT), self.env)
        code = translate('PaySpellMilk', 'amount,stream=False', SCRIPT)
        code = code.replace('):\n', '):\n    global nextMaidPoint, billedMilk, progressionAlarm\n', 1)
        exec(code, self.env)
        self.pay = self.env['PaySpellMilk']
        self.seed('player', 1, 10, 0)

    def notify(self, who, amount=-1, maximum=-1):
        if amount >= 0:
            self.assertEqual(amount, self.get(MILK, who))
        if maximum >= 0:
            self.assertEqual(maximum, self.get(MAXIMUM, who))
        self.meter.append((who, amount, maximum))

    def controller(self):
        self.checks += 1
        return self.q

    def get(self, field, who='player'):
        return self.store.GetFloatValue(who, field)

    def seed(self, who, level, milk, progress):
        for key, value in ((LEVEL, level), (MILK, milk), (POINTS, progress)):
            self.store.SetFloatValue(who, key, value)

    def level_up(self, who, level):
        self.writes.append((who, level))
        self.store.SetFloatValue(who, LEVEL, level)

    def test_discounted_mixed_hands_and_miss(self):
        self.seed('player', 1, 1.25, 99)
        for charge, stream in [(0.25, True), (0.5, False), (0.5, True)]:
            self.pay(charge, stream)
        self.assertEqual(self.get(MILK), 0)
        self.assertEqual(self.get(POINTS), .25)
        self.assertEqual(self.writes, [('player', 2)])
        self.assertEqual(self.env['billedMilk'], .75)
        self.assertLess(self.pay(.25), 0)
        self.assertEqual(self.get(MILK), 0)
        self.assertEqual(self.get(POINTS), .25)

    def test_no_double_credit_or_progress_on_free_or_stale_cast(self):
        self.assertLess(self.pay(0), 0)
        self.assertLess(self.pay(-1), 0)
        self.assertLess(self.pay(10.5), 0)
        self.role = 'markers_only'
        self.assertLess(self.pay(1, True), 0)
        self.assertLess(self.pay(1), 0)
        self.assertEqual(self.get(POINTS), 0)
        self.assertEqual(self.get(MILK), 10)
        self.assertFalse(self.meter)

    def test_meter_uses_final_level_capacity_and_clamped_balance(self):
        self.q.BreastScaleLimit = True
        self.env.update(Quest=NS(GetQuest=lambda _: self.q), calculateMilkLimit=lambda a, level: 4 + 2 * level)
        storage_hooks(self.env)
        self.env['MME_Storage'].setMaidLevel = self.env['setMaidLevel']
        self.seed('player', 1, 12, 99)
        self.pay(1, True)
        self.assertEqual(self.meter, [('player', 8, 8)])
        self.assertEqual(self.get(LEVEL), 2)
        self.assertEqual(self.get(POINTS), 0)

    def test_meter_initialization_and_capacity_only_changes(self):
        class Actor:
            def GetLeveledActorBase(self):
                return NS(GetWeight=lambda: 50)

        actor = Actor()
        self.env.update(getBreastNodeScale=lambda _: 1, calculateMilkLimit=lambda a, level: 4 + 2 * level)
        storage_hooks(self.env)
        self.env['initializeActor'](None)
        self.env['initializeActor'](actor, 1, .5)
        self.env['setMaidLevel'](actor, 2)
        self.env['calculateMilkLimit'] = lambda a, level: 0
        self.env['updateMilkMaximum'](actor)
        self.assertEqual(self.meter, [(actor, .5, 6), (actor, .5, 8), (actor, .5, 1)])

    def test_meter_uses_adjust_result_if_another_consumer_spends_milk(self):
        storage_hooks(self.env)
        def spend(who, key, amount):
            return self.store.AdjustIntValue(who, key, amount - 1)
        self.store.AdjustFloatValue = spend
        self.env['changeMilkCurrent']('player', -.5, False)
        self.assertEqual(self.meter, [('player', 8.5, -1)])

    def test_meter_after_storage_limits_recovery_and_clear(self):
        self.q.BreastScaleLimit = True
        self.q.PiercingCheck = lambda a: 0
        self.env.update(Quest=NS(GetQuest=lambda _: self.q), calculateMilkLimit=lambda a, level: 4 + 2 * level)
        storage_hooks(self.env)
        self.env['initializeActor']('player')
        self.env['getMilkMaximum']('player')
        self.env['getMilkMaximum']('player')
        self.assertEqual(self.meter, [('player', -1, -1), ('player', -1, 6)])
        self.meter.clear()
        self.env['updateMilkCurrent']('player')
        self.env['updateMilkCurrent']('player')
        self.env['changeMilkCurrent']('player', -.25, True)
        self.env['setMilkCurrent']('player', -1, False)
        self.env['changeMilkCurrent']('player', 9, True)
        self.q.PiercingCheck = lambda a: 2
        self.env['setMilkCurrent']('player', 9, True)
        self.env['deregisterActor']('player')
        self.assertEqual(self.meter, [('player', 6, 6), ('player', 5.75, 6), ('player', 0, -1),
                                     ('player', 6, 6), ('player', 9, -1), ('player', -1, -1)])
        self.assertFalse(self.store.HasFloatValue('player', MILK))
        self.assertFalse(self.store.HasFloatValue('player', MAXIMUM))

    def test_detached_cleanup_still_restores_hands(self):
        reset = body('ResetPose')
        self.assertLess(reset.index('If owner == Game.GetPlayer()'), reset.index('If !ending && Self'))
        self.assertIn('If !ending && Self\n            UnregisterForAllControls()', reset)
        self.assertIn('RestoreRight()\n    RestoreLeft()', reset)
        for method in ('StopFlow', 'FinishShow', 'CancelSpray'):
            self.assertRegex(body(method), r'!ending\s+UnregisterForUpdate\(')

    def test_player_npc_and_party_are_independent(self):
        self.env['owner'] = 'npc'
        self.seed('npc', 1, .5, 0)
        self.pay(.5)
        self.assertEqual(self.get(POINTS, 'npc'), .5)
        self.assertEqual(self.get(POINTS), 0)
        self.assertFalse(any(a is None for a, _ in self.store.values))

    def test_ordinary_stream_uses_one_threshold_lookup(self):
        for _ in range(64):
            self.pay(.03125, True)
        self.assertEqual(self.get(POINTS), 2)
        self.assertEqual(self.get(MILK), 8)
        self.assertEqual(self.checks, 1)
        self.assertFalse(self.writes)
        self.assertEqual(self.meter, [('player', 10 - i / 32, -1) for i in range(1, 65)])

    def test_lactacid_limit_and_remainder(self):
        self.seed('player', 0, 4, 49.75)
        self.pay(.5)
        self.assertEqual(self.get(POINTS), 50.25)
        self.assertFalse(self.writes)
        self.lactacid = 1
        self.pay(.25)
        self.assertEqual(self.get(POINTS), .5)
        self.assertEqual(self.writes, [('player', 1)])

    def test_difficulty_change_and_cap(self):
        self.seed('player', 1, 5, 50)
        self.q.TimesMilkedMult = 10
        self.q.MilkLvlCap = 2
        self.pay(.25)
        self.assertEqual(self.get(POINTS), 30.25)
        self.q.MaidLvlCap = False
        self.pay(.25)
        self.assertEqual(self.get(POINTS), .5)
        self.assertEqual(self.writes, [('player', 2), ('player', 3)])

    def test_multiple_levels_update_capacity_once(self):
        self.seed('player', 1, 1, 249.75)
        self.pay(1)
        self.assertEqual(self.get(POINTS), .75)
        self.assertEqual(self.writes, [('player', 3)])

    def test_invalid_multiplier_preserves_credit_and_limits_alarm(self):
        self.q.TimesMilkedMult = 0
        self.pay(1)
        self.pay(.25)
        self.assertEqual(len(self.alarms), 1)
        self.assertEqual(self.get(POINTS), 1.25)
        self.assertEqual(self.meter, [('player', 9, -1), ('player', 8.75, -1)])

    def test_only_four_payment_paths(self):
        self.assertEqual(SCRIPT.count('PaySpellMilk('), 5)
        self.assertIn('confirmedSplash &&', body('FinishShow'))
        self.assertIn('PaySpellMilk(1.0)', body('FinishShow'))
        self.assertIn('PaySpellMilk(charge,true)', body('Spend'))
        shot = body('FireLance')
        volley = body('FireVolley')
        self.assertLess(shot.index('Return launched'), shot.index('PaySpellMilk(cost)'))
        self.assertLess(volley.index('If fired <= 0'), volley.index('cost * fired'))
        self.assertLess(volley.index('cost * fired'), volley.index('PaySpellMilk(bill)'))
        self.assertLess(volley.index('PaySpellMilk(bill)'), volley.index('RecordCost(bill)'))
        self.assertEqual(volley.count('PaySpellMilk('), 1)
        for before in ('cost *= 2', 'burstCapacity =', 'burstHarm =', 'burstAid ='):
            self.assertLess(shot.index(before), shot.index('PaySpellMilk(cost)'))
        self.assertLess(shot.index('PaySpellMilk(cost)'), shot.index('QueueBlast('))
        self.assertNotIn('GetMilkMaidLevel', body('LanceHit'))
        self.assertIn('PressureReady(available,shotCapacity', body('LanceHit'))


class JetReceipts(unittest.TestCase):
    def setUp(self):
        self.now = 0
        self.tickets = []
        self.hits = []
        self.ns = dict(owner='player', logging=False, false=False, true=True, ending=False,
                       boltHead=0, boltTail=0, boltExpiry=None, boltTickets=None, boltSession=1,
                       burstCapacity=10, burstHarm=25, burstAid=10, options={88: 2500},
                       Game=NS(GetPlayer=lambda: 'player'), Utility=NS(Wait=lambda delay: None),
                       LanceHit=lambda *args: self.hits.append(args),
                       Find=lambda key: self.ns['boltTickets'].index(key)
                       if key in self.ns['boltTickets'] else -1,
                       MMEExtensionsNative=NS(GetMovementSlapSession=lambda: 1,
                                              MilkLeakTime=lambda: self.now,
                                              TakeMilkJetContact=lambda who: self.tickets.pop(0)
                                              if self.tickets else 0))
        source = SCRIPT.replace('new Bool[128]', 'new Int[128]').replace('Event BlastImpact(', 'Function BlastImpact(')
        source = source.replace('EndEvent', 'EndFunction').replace('boltTickets.Find(', 'Find(')
        fields = ('boltCapacity,boltHands,boltSupply,boltHarm,boltAid,boltExpiry,'
                  'boltTickets,boltPaired,boltHead,boltTail')
        for name, args in [('QueueBlast', 'hand,supply,ticket,paired=False'), ('BlastImpact', 'victim')]:
            code = translate(name, args, source).replace('):\n', '):\n    global ' + fields + '\n', 1)
            exec(code, self.ns)
        self.pay = self.ns['QueueBlast']
        self.hit = self.ns['BlastImpact']

    def test_miss_then_rapid_hits_on_same_actor(self):
        self.pay(1, 10, 1)
        self.ns.update(burstHarm=28, burstAid=12, burstCapacity=11)
        self.pay(2, 9.5, 2)
        self.pay(1, 9, 3)
        self.tickets = [3, 2, 2]
        for _ in range(3):
            self.hit('target')
        self.assertEqual(self.hits, [('target', 9, 1, 28, 12, 11), ('target', 9.5, 2, 28, 12, 11)])

    def test_merged_shot_counts_only_paid_hands(self):
        self.pay(1, 1.5, 1, True)
        self.pay(2, 1.5, 2)
        self.pay(1, .5, 3)
        self.tickets = [-1, -3, 4]
        for _ in range(3):
            self.hit('target')
        self.assertEqual([hit[2] for hit in self.hits], [3, 1])

    def test_delayed_payment_expiry_and_session_change(self):
        self.tickets = [1]
        self.ns['Utility'].Wait = lambda delay: self.pay(1, 1, 1)
        self.hit('target')
        self.ns['Utility'].Wait = lambda delay: None
        self.pay(2, .5, 2)
        self.now = 4
        self.tickets = [2]
        self.hit('target')
        self.pay(2, 3, 3)
        self.ns['boltSession'] = 2
        self.tickets = [3]
        self.hit('target')
        self.assertEqual(len(self.hits), 1)

    def test_old_callback_cannot_claim_after_recovery(self):
        def reload(delay):
            self.ns['MMEExtensionsNative'].GetMovementSlapSession = lambda: 2
            self.ns['boltSession'] = 2
            self.pay(2, 3, 1)
            self.tickets = [1]
        self.ns['Utility'].Wait = reload
        self.hit('target')
        self.assertFalse(self.hits)
        self.assertEqual(self.tickets, [1])
        self.hit('target')
        self.assertEqual(self.hits, [('target', 3, 2, 25, 10, 10)])


if __name__ == '__main__':
    unittest.main()
