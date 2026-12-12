"""Exercise the shipped roster code and check the menu inventory before packaging."""
from pathlib import Path
from types import SimpleNamespace as NS
import unittest

from build_mcm_catalog import generate, inventory
from test_tentacle_tiers import Memory, translate

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "Source/Scripts"
STATE = (SCRIPTS / "MMEState.psc").read_text()
MENU = (SCRIPTS / "MMEAlertsMCM.psc").read_text()
CATALOG = (SCRIPTS / "MMEMenuCatalog.psc").read_text()


class Slots(list):
    def Find(self, actor):
        return self.index(actor) if actor in self else -1


def actor(problem=""):
    return NS(IsDeleted=lambda: problem == "deleted", IsDead=lambda: problem == "dead",
              IsDisabled=lambda: problem == "disabled", IsChild=lambda: problem == "ineligible")


class State(unittest.TestCase):
    def setUp(self):
        self.storage = Memory()
        self.controller = NS(MilkMaid=Slots([None]*20), MilkSlave=Slots([None]*100))
        self.env = dict(StorageUtil=self.storage, Milk=lambda: self.controller,
                        PapyrusUtil=NS(ActorArray=lambda n: Slots([None]*n),
                                      ResizeActorArray=lambda a, n: Slots(a[:n])),
                        MMEArmorScript=NS(IsMMEMilkMaid=lambda a, q: getattr(a, "marker", False)))
        for name, params in (("Unavailable", "target"), ("Members", "controller, slaves=False"),
                             ("Role", "target, controller"), ("CanRead", "target"),
                             ("Amount", "target"), ("Capacity", "target")):
            exec(translate(name, params, STATE), self.env)

    def test_empty_sparse_duplicate_and_moved_slots(self):
        q = self.controller
        members = self.env["Members"]
        self.assertEqual(members(q), [])
        a, b = actor(), actor()
        q.MilkMaid[0], q.MilkMaid[4], q.MilkMaid[-1] = a, a, b
        self.assertEqual(members(q), [a, b])
        copy = members(q)
        copy.clear()
        self.assertIs(q.MilkMaid[0], a)
        q.MilkMaid[0] = q.MilkMaid[4] = None
        q.MilkSlave[99] = a
        self.assertEqual(members(q), [b])
        self.assertEqual(members(q, True), [a])
        self.assertEqual(self.env["Role"](a, q), "slave")
        q.MilkMaid[2] = a
        self.assertEqual(self.env["Role"](a, q), "both")
        self.assertFalse(self.env["CanRead"](a))

    def test_unavailable_and_stale_markers(self):
        q = self.controller
        for state in ("dead", "deleted", "disabled", "ineligible"):
            a = actor(state)
            q.MilkMaid[0] = a
            self.assertEqual(self.env["Unavailable"](a), state)
            self.assertFalse(self.env["CanRead"](a))
            self.assertFalse(self.env["Members"](q))
        a = actor()
        a.marker = True
        self.assertEqual(self.env["Role"](a, q), "markers_only")
        self.assertFalse(self.env["CanRead"](a))
        self.assertFalse(self.env["CanRead"](None))
        self.assertEqual(self.env["Role"](a, None), "quest_missing")

    def test_missing_is_not_empty(self):
        self.assertEqual(self.env["Amount"](1), -1)
        self.assertEqual(self.env["Capacity"](1), -1)
        self.assertFalse(self.storage.values)
        self.storage.SetFloatValue(1, "MME.MilkMaid.MilkCount", 0)
        self.storage.SetFloatValue(1, "MME.MilkMaid.MilkMaximum", 4)
        self.assertEqual(self.env["Amount"](1), 0)
        self.assertEqual(self.env["Capacity"](1), 4)

    def test_silent_reads_and_array_guards(self):
        self.assertNotRegex(STATE, r"StorageUtil\.(Set|Unset)|MME_Storage\.|RegisterFor|Utility\.Wait|Debug\.")
        self.assertNotRegex(STATE + CATALOG, r"\b(?:MilkMaid|MilkSlave|slots|actors|row) [!=]= None")
        self.assertEqual(STATE.count("MasterDiagnostic("), 1)
        self.assertIn("If MMELog.IsDiagnosticEnabled()\n        MMELog.MasterDiagnostic", STATE)
        self.assertIn("MMEStateTests.Check()", (SCRIPTS / "MMERegressionTests.psc").read_text())


class Menu(unittest.TestCase):
    def test_menu_coverage(self):
        self.assertTrue(CATALOG.endswith(generate(MENU)))
        rows = inventory(MENU)
        self.assertEqual(sum(map(len, rows.values())), 252)
        self.assertEqual(CATALOG.count("~switch~"), 57)
        for controls in rows.values():
            self.assertEqual(len(controls), len(set(row[-1] for row in controls)))
        self.assertIn('If kind != "switch"\n        Return "read_only"', CATALOG)
        self.assertIn("String field = row[0]", CATALOG)
        self.assertIn("JsonUtil.UnsetIntValue(file, field)", CATALOG)
        self.assertLess(CATALOG.index('If kind != "switch"'), CATALOG.index("JsonUtil.SetIntValue("))


if __name__ == "__main__":
    unittest.main()
