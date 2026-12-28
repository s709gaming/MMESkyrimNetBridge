"""Check the shipped regression menu and inject failures into its Papyrus totals."""
from pathlib import Path
import re
from types import SimpleNamespace as Service
import unittest

from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Source/Scripts"
RUNNER = (SOURCE / "MMERegressionTests.psc").read_text(encoding="utf-8-sig")
NATIVE = (SOURCE / "MMENativeTests.psc").read_text(encoding="utf-8-sig")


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

    def test_integer_arrays_do_not_cast_none_in_game(self):
        # Skyrim rejects direct None comparisons for integer arrays.
        for script in (RUNNER, NATIVE):
            self.assertNotRegex(script, r"(?i)\b(suite|dll|reply|sounds|absent|match)\s*[!=]=\s*None")

    def test_each_failure_counts_and_quick_start_is_required(self):
        source = RUNNER.replace("MMEPatronEncounterController encounter", "Actor encounter")
        source = source.replace("Form[] noRoles = new Form[1]", "Actor noRoles = [None]")
        code = translate("RunAll", "", source)
        code = code.replace('" + (total - failed)', '" + str(total - failed)').replace(
            '" + failed + "', '" + str(failed) + "')
        env = {"MMEDevQuickStart": Service(Enabled=lambda: False), "Math": Service(LeftShift=lambda value, bit: value << bit)}
        exec(translate("AddSuite", "counts,index,suite", source).replace('" + index', '" + str(index)'), env)
        exec(translate("AddCheck", "counts,index,passed,label", source), env)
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
            MMELog=Service(MasterDiagnostic=traces.append, Alarm=traces.append, HasDiagnostics=lambda: True),
            MMEExtensionsNative=Service(BeginNativeRegression=lambda: 117, FinishNativeRegression=lambda *a: finished.append(a) or True),
            MMENativeTests=Service(Run=lambda token: [29, int("native" in failures), 0] if token == 117 else None),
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
        cases = groups + singles + ("native",)
        finished = []
        total = sum(range(1, len(groups) + 1)) + len(singles) + 29
        for failures in [(), *((case,) for case in cases), cases]:
            with self.subTest(failures=failures):
                traces.clear()
                finished.clear()
                count = len(failures)
                expected = f"Regression tests: {total - count} passed, {count} failed."
                self.assertEqual(run(), expected)
                mask = sum(1 << i for i, case in enumerate(groups + singles, 5) if case in failures)
                self.assertEqual(finished, [(117, total, count, mask)])
                self.assertEqual(traces[-1], "[MME Regression] " + expected)

        failures = ()
        for legacy in (None, [], [1], [0, 0], [1, 0, 0], [-1, 0], [1, -1], [1, 2], [10001, 0]):
            with self.subTest(legacy=legacy):
                finished.clear()
                env["MMEMimicAlertTests"].Run = lambda: legacy
                self.assertEqual(run(), f"Regression tests: {total - 2} passed, 1 failed.")
                self.assertEqual(finished, [(117, total - 1, 1, 1 << 6)])
        env["MMEMimicAlertTests"].Run = group("mimic")
        hud = (ROOT / "tools/player-milk-bar/prepare.py").read_text()
        overlay = {"runner": source}
        exec(hud[hud.index("anchor='    AddSuite("):hud.index("(out/'MMERegressionTests.psc')")], overlay)
        hud_code = translate("RunAll", "", overlay["runner"])
        hud_code = hud_code.replace('" + (total - failed)', '" + str(total - failed)').replace('" + failed + "', '" + str(failed) + "')
        env["MMEPlayerMilkBarTests"] = Service(Run=lambda: [4, 1])
        exec(hud_code, env)
        self.assertEqual(env["RunAll"](), f"Regression tests: {total + 3} passed, 1 failed.")
        self.assertEqual(finished[-1], (117, total + 4, 1, 1 << 24))

        rejected = f"Regression tests: {total - 29} passed, 1 failed."
        for reply in (None, [], [29, 0], [0, 0, 0], [28, 0, 0], [29, -1, 0], [29, 30, 0], [29, 0, -1], [29, 1, 32]):
            with self.subTest(reply=reply):
                finished.clear()
                env["MMENativeTests"].Run = lambda token: reply
                self.assertEqual(run(), rejected)
                self.assertFalse(finished)
        env["MMENativeTests"].Run = lambda token: [29, 0, 0]
        env["MMEExtensionsNative"].FinishNativeRegression = lambda *a: False
        self.assertEqual(run(), rejected)
        env["MMELog"].HasDiagnostics = lambda: False
        del env["MMEExtensionsNative"]
        self.assertEqual(run(), rejected)

    def test_native_reply_and_installed_binding_failures(self):
        player = object()
        rooms = []
        def scan(room, trained, threshold):
            rooms.append((room[:], trained[:], threshold))
            if player in trained:
                return None if failures & 2 else [0, 1]
            return [] if failures & 1 else [1]
        dll = Service(RunNativeRegression=lambda token: reply, MilkMagicRoom=scan,
                      SameToolValue=lambda left, right: not failures & 4 and left == "1",
                      MilkBarRevision=lambda: 0 if failures & 8 else 1,
                      GetMovementSoundIDsForPace=lambda pace: [99] if failures & 16 else [0])
        env = dict(MMEDevQuickStart=Service(Enabled=lambda: True), Game=Service(GetPlayer=lambda: player),
                   MMEExtensionsNative=dll)
        source = NATIVE.replace("new Actor[2]", "[None, None]").replace("Form[] trained = new Form[2]", "Actor trained = [None, None]")
        exec(translate("Check", "checks,flag,passed", source), env)
        exec(translate("Run", "runId", source), env)
        run = env["Run"]
        failures = 0
        for reply in (None, [], [1, 9, 24], [2, 9, 24, 0], [1, 8, 24, 0], [1, 9, 0, 0],
                      [1, 9, 23, 0], [1, 9, 24, -1], [1, 9, 24, 25]):
            with self.subTest(reply=reply):
                self.assertEqual(run(9), [0, 0, 0])
                self.assertFalse(rooms)
        reply = [1, 9, 24, 2]
        for failures in range(32):
            with self.subTest(failures=failures):
                rooms.clear()
                self.assertEqual(run(9), [29, 2 + failures.bit_count(), failures])
                self.assertEqual(rooms, [([None, player], [None, None], .5), ([None, player], [None, player], .5)])
        del env["MMEExtensionsNative"]
        self.assertEqual(run(0), [0, 0, 0])
        env["MMEDevQuickStart"].Enabled = lambda: False
        self.assertEqual(run(9), [0, 0, 0])


if __name__ == "__main__":
    unittest.main()
