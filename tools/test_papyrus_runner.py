"""Check the shipped regression menu and inject failures into its Papyrus totals."""
from pathlib import Path
import re
from types import SimpleNamespace as Service
import unittest

from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Source/Scripts"
RUNNER = (SOURCE / "MMERegressionTests.psc").read_text(encoding="utf-8-sig")


class PapyrusRunner(unittest.TestCase):
    def test_companion_suites_reach_the_menu_and_package(self):
        package = (ROOT / "build-package.ps1").read_text(encoding="utf-8-sig")
        scripts = "\n".join(re.findall(r"(?m)^\$scriptNames\s*\+?=.*", package))
        menu = (SOURCE / "MMEAlertsMCM.psc").read_text(encoding="utf-8-sig")
        runner = menu.split("String Function RunDeveloperRegression(", 1)[1].split("EndFunction", 1)[0]
        self.assertIn("RunDeveloperRegression(True)", menu)
        self.assertIn("Return RunDeveloperRegression()", menu)
        self.assertRegex(runner, r"(?m)^\s*String \w+ = MMERegressionTests\.RunAll\(\)")
        for script in SOURCE.glob("MME*Tests.psc"):
            with self.subTest(script=script.stem):
                self.assertIn(f'"{script.stem}"', scripts)
                if script.stem != "MMERegressionTests":
                    caller = RUNNER
                    if script.stem == "MMEPatronPoseTests":
                        self.assertIn("MMEPatronServiceTests.Run()", RUNNER)
                        caller = (SOURCE / "MMEPatronServiceTests.psc").read_text()
                    self.assertRegex(caller, rf"(?m)^[^;\n]*\b{script.stem}\.(RunSuite|Run|Check)\(")

    def test_each_failure_counts_and_quick_start_is_required(self):
        source = RUNNER.replace("MMEPatronEncounterController encounter", "Actor encounter")
        source = source.replace("Form[] noRoles = new Form[1]", "Actor noRoles = [None]")
        code = translate("RunAll", "", source)
        code = code.replace('" + (total - failed)', '" + str(total - failed)').replace(
            '" + failed + "', '" + str(failed) + "')
        env = {"MMEDevQuickStart": Service(Enabled=lambda: False)}
        exec(code, env)
        run = env["RunAll"]
        self.assertEqual(run(), "Dev Quick Start is required.")

        # Use different totals to catch a missed or double-counted group.
        groups = ("soreness", "mimic", "targets", "rescue", "drink", "sounds", "travel", "core", "milkfx", "followers", "earnings", "bottles")
        singles = ("patron", "feeding", "menu", "state", "action", "prompt", "sweep")
        traces = []

        def group(name):
            return lambda: [1 + groups.index(name), int(name in failures)]

        flags = {}
        exec(translate("StatusFlags", "milkEnabled,armorEnabled",
                       (SOURCE / "MMEActorPromptState.psc").read_text()), flags)
        exec(translate("SweepDue", "now,last", (SOURCE / "MMEActorPromptState.psc").read_text()), flags)
        env.update(
            MMEActorPromptState=Service(SweepDue=lambda *args: "sweep" in failures or flags["SweepDue"](*args),
                                        StatusFlags=lambda *args: "" if "prompt" in failures
                                        else flags["StatusFlags"](*args)),
            MMEDevQuickStart=Service(Enabled=lambda: True),
            MMELog=Service(MasterDiagnostic=traces.append),
            MMENippleSorenessTests=Service(RunSuite=group("soreness")),
            MMEMimicAlertTests=Service(Run=group("mimic")),
            MMETrapTargetTests=Service(Run=group("targets")),
            RunVendorRescueSuite=group("rescue"),
            RunDrinkRaceSuite=group("drink"),
            RunSoundSuite=group("sounds"),
            MMECoreTests=Service(Run=group("core")),
            MMEActorManagerTests=Service(Run=group("followers")),
            MMEPatronServiceTests=Service(Run=group("earnings")),
            MMEBottleTests=Service(Run=group("bottles")),
            MMEMilkFXTests=Service(Run=group("milkfx")),
            MMEFastTravelProductionTests=Service(Run=group("travel")),
            MMEPatronEncounterAPI=Service(Get=lambda: None if "patron" in failures
                                          else Service(MilkRole=lambda *args: True)),
            MMEFeedingChoice=Service(Resolve=lambda mode, shadow: -1 if "feeding" in failures
                                     else (1 if shadow else -1) if mode == "Shadowman" else 0),
            MMESkyLinkMCMTests=Service(Check=lambda: "menu" not in failures),
            MMEStateTests=Service(Check=lambda: "state" not in failures),
            MMEActionTests=Service(Check=lambda: "action" not in failures),
        )
        cases = groups + singles
        for failures in [(), *((case,) for case in cases), cases]:
            with self.subTest(failures=failures):
                traces.clear()
                count = len(failures)
                expected = f"Regression tests: {sum(range(1, len(groups) + 1)) + len(singles) - count} passed, {count} failed."
                self.assertEqual(run(), expected)
                self.assertEqual(traces[-1], "[MME Regression] " + expected)


if __name__ == "__main__":
    unittest.main()
