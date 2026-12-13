"""Run the roster helper against every slot pair and check all shipped routes."""
from pathlib import Path
import unittest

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


class Core(unittest.TestCase):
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
        from types import SimpleNamespace as Stub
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

    def test_shipped_variants(self):
        estrus = CHOICES / "estrus-unified"
        for folder in (BASE, OSTIM, estrus / "standard/Source/Scripts",
                       estrus / "ostim-only/Source/Scripts"):
            q = (folder / "MilkQUEST.psc").read_text(encoding="utf-8-sig")
            self.assertEqual(q.count("MMECoreFixes.Move("), 2)
            self.assertEqual(q.count("MMECoreFixes.WaitForSeat("), 2)
            self.assertLess(q.index("Int MaidLevel = MME_Storage.getMaidLevel(akActor)"),
                            q.index("MMECoreFixes.ResetProgress("))
            self.assertIn("MME_MilkCycleComplete", q)
            self.assertNotIn('SetIntValue(none,"MME.Progression.', q)
        for folder in (BASE, OSTIM, CHOICES / "sexlab-pplus/Source/Scripts"):
            hook = (folder / "MilkPlayerLoadGame.psc").read_text(encoding="utf-8-sig").lower()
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
