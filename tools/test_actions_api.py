"""Check API 27 boundaries and exercise the shipped slot calculation."""
from pathlib import Path
from types import SimpleNamespace
import unittest

from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Source/Scripts"


def script(name):
    return (SOURCE / f"MME{name}.psc").read_text(encoding="utf-8-sig")


INFO = script("GameInfo")
ACTIONS = script("Actions")
MENU = script("AlertsMCM")


class ActionChecks(unittest.TestCase):
    def test_player_slot_and_mastery_limit(self):
        env = {}
        exec(translate("OpenSlots", "milk", INFO), env)
        slots = env["OpenSlots"]
        self.assertEqual(slots(None), -1)
        milk = SimpleNamespace(IsRunning=lambda: True, MilkMaid=[], Milklvl0fix=lambda: 2)
        self.assertEqual(slots(milk), -1)
        for player in [None, object()]:
            milk.MilkMaid = [player, None, None, None]
            self.assertEqual(slots(milk), 2)
            milk.MilkMaid[3] = object()
            self.assertEqual(slots(milk), 1)
            milk.MilkMaid[1] = milk.MilkMaid[3]
            self.assertEqual(slots(milk), 0)
            milk.MilkMaid = [player, None]
            self.assertEqual(slots(milk), 1)

    def test_no_gameplay_in_queries(self):
        checks = ACTIONS.split("String Function Submit(")[0]
        for text in (INFO, checks):
            self.assertNotRegex(text, r"AddItem|RemoveItem|EquipItem|StorageUtil\.(Set|Adjust)|Utility\.Wait|Debug\.")
        manual = script("SelfMilking").split("String Function GetManualBlockReason(")[1]
        self.assertNotIn("MME_Storage.getMilkCurrent", manual)
        self.assertIn("MMEState.Amount(candidate)", manual)
        self.assertIn('StorageUtil.GetFloatValue(candidate, "MMEExtensions.ManualMilk.DispatchTime"', manual.split("EndFunction")[0])

    def test_confirm_only_the_requested_session(self):
        self.assertIn("MMEMilkingSource.GetLastSession(target) == expected", ACTIONS)
        self.assertIn("SessionResult(target, previous + 1)", ACTIONS)
        self.assertIn("actionSessions[i] == session", MENU)
        self.assertIn('actionStages[slot] != "queued"', MENU)
        self.assertIn('ticket != NextTicket(target, actionName)', MENU)
        self.assertIn("actionActors[slot] != target.GetFormID()", MENU)
        self.assertIn('ModEvent.Create("MMEExtensions_ActionResult")', MENU)
        self.assertIn("UnregisterForModEvent", MENU)
        self.assertNotIn("TryCreateMilkMaidForcedAnimated", ACTIONS)
        self.assertNotRegex(ACTIONS, r"AssignSlot|RemoveItem|changeMilkCurrent|SingleMaidReset")
        self.assertNotIn("RegisterForUpdate", ACTIONS)

    def test_public_and_package_links(self):
        api = script("ExtensionsAPI")
        for name in ("GetActionBlockReason", "CheckAction", "RequestAction", "GetActionResult",
                     "GetMilkInventory", "GetMilkMaidProgress", "GetMilkProductionStatus",
                     "GetNearbyMilkMaids", "GetMilkMaidSlotsAvailable", "GetFeatureAvailability",
                     "GetMilkMaidCreationBlockReason", "GetActiveMilkEffects", "GetMilkCooldowns"):
            self.assertIn("Function " + name + "(", api)
        package = (ROOT / "build-package.ps1").read_text()
        for name in ("MMEActionTests", "MMEGameInfo", "MMEActions"):
            self.assertIn(f'"{name}"', package)
        self.assertIn("MMEActionTests.Check()", script("RegressionTests"))


if __name__ == "__main__":
    unittest.main()
