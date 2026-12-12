"""Check the three MCM owners and both entry points without changing a save."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Source/Scripts"


def script(name):
    return (SOURCE / (name + ".psc")).read_text(encoding="utf-8-sig")


class MenuSettings(unittest.TestCase):
    def test_both_routes_share_the_allowlist(self):
        core = script("MMEMCMSettings")
        keys = re.findall(r'Return "([^"]+)"', core.split("EndFunction")[0])
        self.assertEqual(keys, ["feeding.animation", "logging.papyrus", "traps.chestChance"])
        self.assertIn('MMEMCMSettings.Request(settingKey, operation, value, "SkyLink")', script("MMESkyLinkMCM"))
        menu = script("MMEAlertsMCM")
        self.assertIn('MMEMCMSettings.Request(settingKey, operation, value, "SkyrimNet")', menu)
        self.assertIn('MMESettingReply = requestId + "|" + answer', menu)
        self.assertNotRegex(core, r"JsonUtil\.Set\w+\(\w+, settingKey|RegisterFor|Utility\.Wait|Debug\.")
        self.assertIn('"MMEMCMSettings"', (ROOT / "build-package.ps1").read_text())
        self.assertIn('MMESkyLinkMCMTests.Check()', script("MMERegressionTests"))

    def test_menu_and_game_use_the_same_settings(self):
        menu, core = script("MMEAlertsMCM"), script("MMEMCMSettings")
        self.assertIn('MMEFeedingChoice.SetMode(modes[index])', menu)
        self.assertIn('MMEFeedingChoice.SetModeFrom(value, origin)', core)
        self.assertIn('MMEMCMSettings.SaveNumber(True, (!MMELog.IsDiagnosticEnabled()) as Int, "MCM")', menu)
        self.assertIn('MMEMCMSettings.SaveNumber(False, value as Int, "MCM")', menu)
        self.assertIn('SetSliderOptionValueST(MMEMCMSettings.ChestChance()', menu)
        self.assertIn('SetSliderDialogInterval(5.0)', menu.split('State PoolChance')[1].split("EndState")[0])
        self.assertIn('number < 0 || number > 100 || number % 5 != 0', core)
        self.assertIn('value != (percent as String)', core)
        self.assertIn('"chestEventPoolChance", 10', script("MMEChestEventPool"))
        self.assertIn('"chestEventPoolChance", 10', core)
        self.assertIn('"' + '|'.join(map(str, range(0, 101, 5))) + '"', core)

    def test_save_failure_and_silent_reads(self):
        for name, unchanged, rollback in (
            ("MMEFeedingChoice", "If old == values[idx]", "UnsetStringValue"),
            ("MMEMCMSettings", "If previous != number", "UnsetIntValue"),
        ):
            owner = script(name)
            self.assertLess(owner.index(unchanged), owner.index("If !JsonUtil.Save"))
            failure, after = owner.split('If !JsonUtil.Save', 1)[1].split('Return "save_failed"', 1)
            self.assertIn(rollback, failure)
            self.assertNotIn('ReportMasterLoggingState', failure)
            self.assertLess(after.index("If MMELog.IsDiagnosticEnabled()"), after.index("[MME Settings]"))
        self.assertNotIn("MMELog.", script("MMESkyLinkMCM"))
        self.assertNotIn("MasterDiagnostic", script("MMEMCMSettings").split("String Function Request(")[1])


if __name__ == "__main__":
    unittest.main()
