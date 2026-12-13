"""Run the roster helper against every slot pair and check all shipped routes."""
from pathlib import Path
import re
import unittest
from types import SimpleNamespace as Stub

from localization_contract import papyrus_code

from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "Source/MMECompatibilityOverrides"
CHOICES = ROOT / "fomod/choices"
OSTIM = CHOICES / "ostim-only/Source/Scripts"
HELPER = (ROOT / "Source/Scripts/MMECoreFixes.psc").read_text(encoding="utf-8-sig")
env = {}
exec(translate("Move", "origin, fromSlot, destination, toSlot, target", HELPER), env)
move = env["Move"]
exec(translate("WaitForSeat", "target, entering", HELPER), env)


class Roster(list):
    def Find(self, actor, start=0):
        return self.index(actor, start) if actor in self[start:] else -1


def storage_setter(name, **services):
    # The original MME scripts use lowercase keywords.
    source = (BASE / "MME_Storage.psc").read_text(encoding="utf-8-sig")
    keywords = ("Function", "EndFunction", "Float", "If", "ElseIf", "Else", "EndIf", "Return")
    for word in keywords:
        source = re.sub(r"(?m)^(\s*)(?:bool )?" + word.lower() + r"\b", r"\g<1>" + word, source)
    services.update(true=True, false=False)
    exec(translate(name, "akActor, Value", source), services)
    return services[name]


class Core(unittest.TestCase):
    def test_lactacid_and_pain_limits(self):
        saved = {}
        storage = Stub(SetFloatValue=lambda actor, key, value: saved.update({(actor, key): value}))
        dose = storage_setter("setLactacidCurrent", StorageUtil=storage)
        pain = storage_setter("setPainCurrent", StorageUtil=storage, getPainMaximum=lambda actor: 4)
        for setter, key, cases in [
            (dose, "LactacidCount", [(-1, 0, False), (0, 0, True), (50, 50, True)]),
            (pain, "PainCount", [(-1, 0, False), (4, 4, True), (5, 4, False)]),
        ]:
            for requested, expected, accepted in cases:
                self.assertEqual(setter("NPC", requested), accepted)
                self.assertEqual(saved["NPC", "MME.MilkMaid." + key], expected)
    def test_all_slot_pairs(self):
        player, npc, other = object(), object(), object()
        for i in range(1, 20):
            for j in range(1, 100):
                maids = Roster([player] + [other] * 19)
                slaves = Roster([other] * 100)
                maids[i], slaves[j] = npc, None
                previous = maids[:], slaves[:]
                self.assertTrue(move(maids, i, slaves, j, npc))
                self.assertEqual((maids[0], maids[i], slaves[j]), (player, None, npc))
                self.assertTrue(move(slaves, j, maids, i, npc))
                self.assertEqual((maids, slaves), previous)

    def test_rejection_preserves_both_lists(self):
        for a, b, i, j in [
            ([0, 1], [0, 2], 1, 1), ([0, 1], [0, 1, None], 1, 2),
            ([0, 1, 1], [0, None], 1, 1), ([0, 1], [None, None], 1, 0),
            ([0, 1], [0, None], 1, 2), ([0, 1], [0, None], 0, 1),
            ([0, 1], [0, None], -1, 1), ([0, 1], [0, None], 1, -1),
        ]:
            source, dest = Roster(a), Roster(b)
            self.assertFalse(move(source, i, dest, j, 1))
            self.assertEqual((source, dest), (a, b))

    def test_seat_timeout_and_recovery(self):
        waits, faults = [], []
        env.update(Utility=Stub(Wait=waits.append), Fault=lambda *a: faults.append(a),
                   ClearFault=lambda *a: faults.clear())
        actor = Stub(IsDead=lambda: False, IsDisabled=lambda: False, GetSitState=lambda: 2)
        self.assertFalse(env["WaitForSeat"](actor, True))
        self.assertEqual((sum(waits), len(faults)), (30, 1))
        actor.GetSitState = lambda: 3
        self.assertTrue(env["WaitForSeat"](actor, True))
        self.assertFalse(faults)
        self.assertFalse(env["WaitForSeat"](actor, False))
        actor.GetSitState = lambda: 0
        self.assertTrue(env["WaitForSeat"](actor, False))
        self.assertFalse(faults)

    def test_first_slave_slot_and_occupied_destination(self):
        player, npc, other = object(), object(), object()
        slaves, maids = Roster([npc]), Roster([player, other])
        self.assertFalse(move(slaves, 0, maids, 1, npc))
        self.assertEqual((slaves, maids), ([npc], [player, other]))
        maids[1] = None
        self.assertTrue(move(slaves, 0, maids, 1, npc))
        self.assertEqual((slaves, maids), ([None], [player, npc]))

    def test_inactive_actor_cannot_start_seat_wait(self):
        def unexpected(*args):
            self.fail("An unavailable actor must leave before waiting or changing alarms")
        local = dict(Utility=Stub(Wait=unexpected), Fault=unexpected, ClearFault=unexpected)
        exec(translate("WaitForSeat", "target, entering", HELPER), local)
        for dead, disabled in ((True, False), (False, True)):
            actor = Stub(IsDead=lambda: dead, IsDisabled=lambda: disabled, GetSitState=unexpected)
            for entering in (True, False):
                self.assertFalse(local["WaitForSeat"](None, entering))
                self.assertFalse(local["WaitForSeat"](actor, entering))

    def test_progress_requires_all_three_conditions(self):
        local = {}
        exec(translate("ResetProgress", "generation, level, milk", HELPER), local)
        for rate in (0, 0.01):
            for level in (0, 1):
                for amount in (0, 0.99, 1):
                    self.assertEqual(local["ResetProgress"](rate, level, amount),
                                     (rate, level) == (0, 0) and amount < 1)

    def test_fault_suppression_is_per_actor_and_operation(self):
        messages, values = [], {}
        storage = Stub(GetIntValue=lambda actor, key: values.get((actor, key), 0),
                       SetIntValue=lambda actor, key, value: values.update({(actor, key): value}),
                       HasIntValue=lambda actor, key: (actor, key) in values,
                       UnsetIntValue=lambda actor, key: values.pop((actor, key)))
        local = dict(StorageUtil=storage, MMELog=Stub(Alarm=messages.append))
        exec(translate("Fault", "operation, target, reason", HELPER), local)
        exec(translate("ClearFault", "operation, target", HELPER), local)
        for actor in ("A", "B"):
            for _ in range(2):
                local["Fault"]("seat", actor, "stuck")
        local["Fault"]("convert", "A", "duplicate")
        self.assertEqual(len(messages), 3)
        local["ClearFault"]("seat", "A")
        local["Fault"]("seat", "A", "stuck")
        local["Fault"]("seat", "B", "stuck")
        self.assertEqual(len(messages), 4)
        self.assertIn("actor=A", messages[-1])

    def test_comments_cannot_hide_a_player_message_change(self):
        statement = 'Debug.Notification("Keep this; {name}")'
        self.assertEqual(papyrus_code('{Help}\n' + statement + ' ; note'), statement)
        self.assertNotEqual(papyrus_code(statement), papyrus_code(statement.replace('name', 'actor')))

    def test_shipped_variants(self):
        estrus = CHOICES / "estrus-unified"
        for folder in (BASE, OSTIM, estrus / "standard/Source/Scripts",
                       estrus / "ostim-only/Source/Scripts"):
            q = (folder / "MilkQUEST.psc").read_text(encoding="utf-8-sig")
            for reason in ("Well Milked", "no milk", "no free Milk Maid slot", "no free slave slot"):
                lines = [line for line in q.splitlines() if " | reason=" + reason + '"' in line]
                self.assertEqual(len(lines), 1, (folder, reason))
                self.assertTrue(lines[0].strip().startswith('MMELog.MasterDiagnostic("[MME Core] skipped'))
            self.assertEqual(q.count("MMECoreFixes.Move("), 2)
            self.assertEqual(q.count("MMECoreFixes.WaitForSeat("), 2)
            self.assertLess(q.index("Int MaidLevel = MME_Storage.getMaidLevel(akActor)"),
                            q.index("MMECoreFixes.ResetProgress("))
            self.assertIn("MME_MilkCycleComplete", q)
            self.assertNotIn('SetIntValue(none,"MME.Progression.', q)
        for folder in (BASE, OSTIM, CHOICES / "sexlab-pplus/Source/Scripts"):
            hook = (folder / "MilkPlayerLoadGame.psc").read_text(encoding="utf-8-sig").lower()
            self.assertIn('mmelog.masterdiagnostic("[mme core] skipped | action=milk request', hook)
            toggle = hook.split("event onslavetoggle(")[1].split("endevent")[0]
            self.assertIn("milkq.milkmaid.find", toggle)
            self.assertIn("milkq.milkslave.find", toggle)

    def test_quiet_storage_and_unnamed_market(self):
        storage = (BASE / "MME_Storage.psc").read_text(encoding="utf-8-sig").lower()
        self.assertNotIn("debug.trace(", storage)
        econ = (BASE / "MilkECON.psc").read_text(encoding="utf-8-sig")
        self.assertLess(econ.index("If !marketLocation"), econ.index("marketLocation.GetName()"))
        cycle = econ.split("Function EndMilkEcoCycle()")[1].split("EndFunction")[0]
        self.assertEqual(cycle.count("GetCurrentLocation()"), 1)


if __name__ == "__main__":
    unittest.main()
