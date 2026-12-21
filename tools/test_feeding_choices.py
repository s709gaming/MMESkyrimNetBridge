"""Check the shipped registrations against each other and exercise the actual chooser."""
import json
from types import SimpleNamespace
from test_tentacle_tiers import translate
import re
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CHOICES = ROOT / "fomod/choices"
COMMON = CHOICES / "breastfeeding-scenes"
REG = CHOICES / "sexlab-pplus/SKSE/SexLab/Registry"
ANIMS = COMMON / "meshes/actors/character/animations/MMEFeeding"
BASE = ROOT / "Source/Scripts"
BACKEND = Path("Source/Scripts/MMESexLabBreastfeedingBackend.psc")
def read(p):
    return p.read_text(encoding="utf-8-sig")
def data(p):
    return json.loads(read(p))

class Feeding(unittest.TestCase):
    def test_all_eligible_slots(self):
        src = read(BASE/"MMEFeedingChoice.psc")
        self.assertEqual(re.findall(r'values\[\d\] = "(.*?)"',src), ["Random","Original","Shadowman"])
        draws = []
        def roll(low, high):
            self.assertEqual((low, high), (0, 1))
            draws.append(slot)
            return slot
        ns = dict(Utility=SimpleNamespace(RandomInt=roll), GetMode=lambda: mode,
                  MMELog=SimpleNamespace(MasterDiagnostic=lambda message: None))
        exec(translate("Resolve", "mode, shadow", src), ns)
        exec(translate("Draw", "shadow", src), ns)
        for mode, registered, expected in [
            ("Random", True, [0, 1]), ("Random", False, [0, 0]),
            ("Original", True, [0, 0]), ("Original", False, [0, 0]),
            ("Shadowman", True, [1, 1]), ("Shadowman", False, [-1, -1]),
        ]:
            draws.clear()
            for slot in (0, 1):
                self.assertEqual(ns["Draw"](registered), expected[slot])
            self.assertEqual(draws, [0, 1] if mode == "Random" and registered else [])
        self.assertIn('If idx < 0\n        Return "Random"',src)

    def test_all_events_and_actor_order(self):
        pack=data(REG/"Source/MMEFeeding.slsb.json")
        classic=data(CHOICES/"breastfeeding-classic/SLAnims/json/MMEFeeding.json")["animations"]
        events={line.split()[-2]:line.split()[-1] for line in read(ANIMS/"FNIS_MMEFeeding_List.txt").splitlines() if line.startswith("b ")}
        self.assertEqual(set(pack["scenes"]), {"mfbshd01"})
        self.assertEqual([a["id"] for a in classic], ["MMEFeedingShadowman"])
        self.assertEqual({p.name for p in ANIMS.glob("*.hkx")}, set(events.values()))
        self.assertEqual(len(events),2)
        behavior=(COMMON/"meshes/actors/character/behaviors/FNIS_MMEFeeding_Behavior.hkx").read_bytes()
        registry=(REG/"MMEFeeding.slr").read_bytes()
        anim = classic[0]
        scene = pack["scenes"]["mfbshd01"]
        self.assertIn(b"mfbshd01", registry)
        self.assertNotIn(b"mfbace01", registry)
        scenes = COMMON / "SKSE/Plugins/OStim/scenes/MMEExtensions/2P/MF"
        self.assertEqual({p.stem for p in scenes.glob("*.json")}, {anim["id"]})
        ost = data(scenes / (anim["id"] + ".json"))
        self.assertEqual(ost["actions"],[dict(type="suckingnipples",actor=0,target=1)])
        self.assertEqual([a["intendedSex"] for a in ost["actors"]],["male","female"])
        self.assertEqual([a["type"] for a in anim["actors"]],["Female","Male"])
        self.assertEqual(len(scene["stages"]), 1)
        self.assertEqual(len(ost["speeds"]), 1)
        for i,stage in enumerate(scene["stages"]):
            for j,pos in enumerate(stage["positions"]):
                raw=pos["event"][0]
                event=pack["prefix_hash"]+raw
                self.assertEqual(event,ost["speeds"][i]["animation"]+"_"+str(1-j))
                self.assertEqual(event,anim["actors"][j]["stages"][i]["id"])
                self.assertEqual(events[event].lower(),raw.lower()+".hkx")
                self.assertTrue((ANIMS/events[event]).is_file())
                self.assertIn(raw.encode(),registry)
                self.assertIn(raw.encode().lower(),behavior.lower())

    def test_dispatch_and_footprints(self):
        classic=read(ROOT/BACKEND)
        plus=read(CHOICES/"sexlab-pplus"/BACKEND)
        for s,ids in [(classic,["MMEFeedingShadowman"]),(plus,["mfbshd01"])]:
            start,recognize=s.split("Bool Function IsBreastfeedingThread")
            self.assertEqual(start.count("MMEFeedingChoice.Draw("),1)
            for id in ids:
                self.assertIn(id,start)
                self.assertIn(id,recognize)
            self.assertIn("MMELog.MasterDiagnostic",start)
        self.assertIn("ValidateScene",plus)
        self.assertIn("shadow.Enabled",classic)
        self.assertIn("GetRandomSceneWithActionForActorAndTarget",read(BASE/"MMEOStimIntegration.psc"))
        for root in [ROOT,CHOICES/"ostim-only"]:
            self.assertIn('diagnostic, "scene selected=" + sceneID',read(root/"Source/Scripts/MMEDebug.psc"))
        cfg=ET.parse(ROOT/"fomod/ModuleConfig.xml")
        self.assertIsNotNone(cfg.find(".//requiredInstallFiles/folder[@source='fomod/choices/breastfeeding-scenes']"))
        self.assertIsNotNone(cfg.find(".//plugin[@name='Standard SexLab (OStim Compatible)']/files/folder[@source='fomod/choices/breastfeeding-classic']"))

if __name__=="__main__":
    unittest.main()
