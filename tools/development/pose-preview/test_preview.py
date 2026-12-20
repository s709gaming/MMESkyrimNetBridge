"""Exercise the temporary Papyrus preview with a simulated clock and missing files."""
from pathlib import Path
from types import SimpleNamespace as Box
import sys
import unittest

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1]))
from test_tentacle_tiers import translate

source = (HERE.parents[2] / "Source/Scripts/MMEPosePreview.psc").read_text()


class PreviewTests(unittest.TestCase):
    def setUp(self):
        self.now = 0
        self.pauses = []
        self.files = set()
        self.menu = Box(PreviewOwner="test", PreviewStop=False)
        self.player = Box(IsInCombat=lambda: False, IsDead=lambda: False)
        self.api = dict(Utility=Box(GetCurrentRealTime=lambda: self.now, Wait=self.wait),
                        MiscUtil=Box(FileExists=self.files.__contains__),
                        StringUtil=Box(Find=str.find, Substring=lambda s, i: s[i:]),
                        MMEAnimationSafety=Box(Owns=lambda *_: True, GetResetBlockReason=lambda *_: ""),
                        MMEExtensionsNative=Box(IsPlayerMovingOnFoot=lambda: False))
        for name, args in [("Folder", ""), ("Available", ""), ("Clip", "pose"),
                           ("PreviewCamera", "starting"), ("Hold", "menu, player, milk, owner, started")]:
            exec(translate(name, args, source), self.api)

    def wait(self, seconds):
        self.now += seconds + (self.pauses.pop(0) if self.pauses else 0)
        self.assertLess(self.now, 60)

    def hold(self):
        return self.api["Hold"](self.menu, self.player, None, "test", 0)

    def test_requires_both_files(self):
        self.assertFalse(self.api["Available"]())
        self.files.add(self.api["Folder"]() + "FNIS_CP_Elsie_List.txt")
        self.assertFalse(self.api["Available"]())
        self.files.add("Data/meshes/actors/character/behaviors/FNIS_CP_Elsie_Behavior.hkx")
        self.assertTrue(self.api["Available"]())

    def test_filenames(self):
        for name, file in [("ELVHornyA", "ELVHornyA.hkx"), ("ELVCrawling", "Crawling.hkx")]:
            self.assertEqual(self.api["Clip"](name), self.api["Folder"]() + file)

    def test_idle_camera_restores_only_our_change(self):
        memory = {}
        utility = self.api["Utility"]
        utility.GetINIFloat = lambda key: utility.delay
        utility.SetINIFloat = lambda key, value: setattr(utility, "delay", value)
        self.api["JsonUtil"] = Box(
            GetFloatValue=lambda _, k, default: memory.get(k, default),
            SetFloatValue=lambda _, k, v: memory.update({k: v}),
            UnsetFloatValue=lambda _, k: memory.pop(k))
        for initial in (0, 120, 450):
            utility.delay = initial
            self.api["PreviewCamera"](True)
            self.assertEqual(utility.delay, 300 if initial == 120 else initial)
            self.api["PreviewCamera"](False)
            self.assertEqual(utility.delay, initial)
            self.assertFalse(memory)
        utility.delay = 120
        self.api["PreviewCamera"](True)
        utility.delay = 60
        self.api["PreviewCamera"](False)
        self.assertEqual(utility.delay, 60)

    def test_ten_seconds(self):
        self.assertEqual(self.hold(), "")
        self.assertAlmostEqual(self.now, 10)

    def test_time_in_menu(self):
        self.pauses = [15]
        self.hold()
        self.assertAlmostEqual(self.now, 25)

    def test_stop_and_reload(self):
        self.menu.PreviewStop = True
        self.hold()
        self.menu.PreviewStop = False
        self.menu.PreviewOwner = "new run"
        self.hold()
        self.assertEqual(self.now, 0)

    def test_interruptions(self):
        self.player.IsInCombat = lambda: True
        self.assertEqual(self.hold(), "player busy")
        self.player.IsInCombat = lambda: False
        self.api["MMEExtensionsNative"].IsPlayerMovingOnFoot = lambda: True
        self.assertEqual(self.hold(), "player moved")
        self.api["MMEAnimationSafety"].Owns = lambda *_: False
        self.assertEqual(self.hold(), "another animation started")
        self.assertEqual(self.now, 0)


if __name__ == "__main__":
    unittest.main()
