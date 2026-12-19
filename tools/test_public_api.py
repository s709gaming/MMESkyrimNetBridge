"""Exercise the shipped roster code and check the menu inventory before packaging."""
from pathlib import Path
from types import SimpleNamespace as NS
import unittest

from build_mcm_catalog import controls, generate, inventory, LINKED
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


class Followers(unittest.TestCase):
    def setUp(self):
        class Alias:
            occupant = None
            refuse = False

            def GetActorRef(self):
                return self.occupant

            def Clear(self):
                self.occupant = None

            def ForceRefTo(self, who):
                if not self.refuse:
                    self.occupant = who

        self.roster = [Alias() for _ in range(11)]
        self.shields = [Alias() for _ in range(11)]
        self.alarms = []
        self.env = dict(Slots=self.roster, Shields=self.shields, ProtectionOff=False,
                        Writing=False, Ready=True, Revision=1,
                        Alarm=lambda who, reason: self.alarms.append(who))
        source = (SCRIPTS / "MMEActorManager.psc").read_text()
        for name, args in (("Protect", "i, who"), ("ApplyProtection", ""), ("SetEssential", "value")):
            code = translate(name, args, source).replace(' + i)', ' + str(i))')
            if name == "SetEssential":
                code = code.replace("value):", "value):\n    global Writing, ProtectionOff, Revision")
            exec(code, self.env)
        assignment = (SCRIPTS / "MMEActorAssignment.psc").read_text()
        exec(translate("ShowTiming", "requested, recorded", assignment), self.env)

    def test_ten_slots_toggle_dismiss_and_reuse(self):
        actors = [object() for _ in range(11)]
        for i, actor in enumerate(actors):
            self.roster[i].occupant = actor
        for enabled in (True, False, True):
            self.assertTrue(self.env["SetEssential"](enabled))
            self.assertIsNone(self.shields[0].occupant)
            for i in range(1, 11):
                self.assertIs(self.shields[i].occupant, actors[i] if enabled else None)
                self.assertIs(self.roster[i].occupant, actors[i])
        self.assertTrue(self.env["Protect"](10, None))
        self.assertIsNone(self.shields[10].occupant)
        replacement = object()
        self.assertTrue(self.env["Protect"](10, replacement))
        self.assertIs(self.shields[10].occupant, replacement)
        self.assertEqual(self.alarms, [])

    def test_failure_rolls_back_and_releases_write_lock(self):
        self.roster[1].occupant = object()
        self.roster[10].occupant = object()
        self.shields[10].refuse = True
        self.assertTrue(self.env["SetEssential"](False))
        self.assertFalse(self.env["SetEssential"](True))
        self.assertTrue(self.env["ProtectionOff"])
        self.assertFalse(self.env["Writing"])
        self.assertTrue(all(a.occupant is None for a in self.shields))
        self.assertEqual(self.alarms, [self.roster[10].occupant])

    def test_empty_slots_and_competing_changes(self):
        self.shields[3].occupant = object()
        self.assertTrue(self.env["ApplyProtection"]())
        self.assertIsNone(self.shields[3].occupant)
        self.env["Writing"] = True
        self.assertFalse(self.env["SetEssential"](False))
        self.assertFalse(self.env["ProtectionOff"])
        self.assertEqual(self.env["Revision"], 1)

    def test_order_timing_scope(self):
        show = self.env["ShowTiming"]
        self.assertTrue(show(0, 42))
        self.assertTrue(show(42, 42))
        self.assertFalse(show(42, 17))
        self.assertFalse(show(42, 0))


class Menu(unittest.TestCase):
    def test_tool_catalog_and_papyrus_agree(self):
        api = (SCRIPTS / "MMEExtensionsAPI.psc").read_text()
        version = int(api.split("Int Function GetAPIVersion()", 1)[1].split("Return", 1)[1].split()[0])
        self.assertEqual(version, 32)
        self.assertIn('{"api",%d}' % version, (ROOT / "src/ToolBridge.cpp").read_text())


    def test_menu_coverage(self):
        self.assertTrue(CATALOG.endswith(generate(MENU)))
        rows = inventory(MENU)
        # The leak selector joins landing sound as an enum outside the JSON toggle/slider inventory.
        self.assertEqual(sum(map(len, rows.values())), 254)
        groups, limits = controls(MENU)
        entries = {field: kind for rows in groups.values() for field, kind, _, _ in rows}
        self.assertEqual(len(entries), 266)
        self.assertIn(("followDistance", "enum", "Normal", "Follow Distance"), groups["general"])
        self.assertIn(("essentialFollowers", "switch", "1", "Essential Followers"), groups["general"])
        self.assertIn(("followerControls", "switch", "1", "Follower Controls"), groups["general"])
        self.assertIn(("leakAtFullness", "switch", "1", "Leak at Fullness"), groups["body"])
        self.assertIn(("milkLeakProvider", "enum", "Original MME", "Milk Leak Effect"), groups["body"])
        self.assertIn(("enableMilkLeaks", "switch", "1", "Enable Milk Leaking"), groups["body"])
        self.assertIn('MMEMenuCatalog.Request("body.milkLeakProvider", "set", choices[index], "MCM")', MENU)
        self.assertIn(("enableMCPNotifications", "switch", "1", "MCP Notifications"), groups["general"])
        self.assertIn(("landingSound", "enum", "Moan Slap (Random)", "Landing Sound"), groups["body"])
        self.assertIn('MMEMenuCatalog.Request("body.landingSound", "set", choices[index], "MCM")', MENU)
        self.assertIn("choices = MMEMovementSounds.LandingOptions()", CATALOG)
        self.assertIn(("landingVolume", "float_slider", "200.0", "Landing Volume"), groups["body"])
        self.assertIn("landingVolume", limits["range|0|300|5|%"])
        self.assertEqual(sum(kind == "switch" for kind in entries.values()), 163)
        self.assertEqual({field for field, kind in entries.items() if kind == "toggle"}, {"enableMMEExtensions"})
        self.assertEqual({field for field, kind in entries.items() if kind.endswith("_slider")},
                         {field for fields in limits.values() for field in fields} | LINKED)
        self.assertIn("armorStripNarrationCooldown", limits["range|0|3600|60|seconds"])
        for options in groups.values():
            self.assertEqual(len(options), len(set(row[-1] for row in options)))
        self.assertIn("String field = row[0]", CATALOG)
        for number in ("Int", "Float"):
            self.assertIn(f"JsonUtil.Unset{number}Value(file, field)", CATALOG)
        self.assertLess(CATALOG.index("If !ValidTick(value, choices)"), CATALOG.index("If !SavePreference("))

    def test_new_rows_require_explicit_review(self):
        row = 'AddToggleOption(MMELocalization.Text("Future"), JsonUtil.GetIntValue(SettingsFile, "future", 0) == 1)'
        menu = MENU.replace("Function DrawGeneralPage()", "Function DrawGeneralPage()\n    " + row)
        self.assertIn("future~toggle~0~Future", generate(menu))
        self.assertIn('String choices = "read_only"', CATALOG)

    def test_menu_refresh_is_shared(self):
        import re
        handlers = MENU.split("Function PreferenceChanged(", 1)[1].split("EndFunction", 1)[0]
        callbacks = re.findall(r'PreferenceChanged\("(\w+)"', MENU)
        self.assertCountEqual(callbacks, re.findall(r'field == "(\w+)"', handlers))
        self.assertIn("menu.PreferenceChanged(field, number == 1)", CATALOG)
        self.assertIn("MMEOriginalSettings.SetSlider(None, field", CATALOG)
        self.assertIn("MMENippleSoreness.SetRadius(number)", CATALOG)
        self.assertIn("MMENippleSoreness.SetLengthEnabled(number == 1)", CATALOG)
        self.assertNotRegex(CATALOG, r"RegisterFor|Utility\.Wait|Debug\.")
        self.assertIn("If MMELog.IsDiagnosticEnabled()\n        MMELog.MasterDiagnostic", CATALOG)


if __name__ == "__main__":
    unittest.main()
