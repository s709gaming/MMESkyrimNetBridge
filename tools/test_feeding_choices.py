"""Check the shipped registrations against each other and exercise the actual chooser."""
import itertools
import json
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
        body = src.split("Int Function Resolve(",1)[1].split("\n",1)[1].split("EndFunction")[0]
        code = "def resolve(ace, shadow, slot):\n"
        for line in body.splitlines():
            if not line.strip() or line.strip()=="EndIf":
                continue
            line=line.replace("If ","if ").replace(" && "," and ").replace("(ace as Int)","int(ace)").replace("Return ","return ")
            code += line + (":" if line.lstrip().startswith("if ") else "") + "\n"
        ns={}
        exec(code,ns)
        self.assertIn("Utility.RandomInt(0, count)",src)
        for a,s in itertools.product([False,True],repeat=2):
            self.assertEqual([ns["resolve"](a,s,n) for n in range(1+a+s)], [0]+([1] if a else [])+([2] if s else []))

    def test_all_events_and_actor_order(self):
        pack=data(REG/"Source/MMEFeeding.slsb.json")
        classic=data(CHOICES/"breastfeeding-classic/SLAnims/json/MMEFeeding.json")["animations"]
        events={line.split()[-2]:line.split()[-1] for line in read(ANIMS/"FNIS_MMEFeeding_List.txt").splitlines() if line.startswith("b ")}
        self.assertEqual(len(events),10)
        behavior=(COMMON/"meshes/actors/character/behaviors/FNIS_MMEFeeding_Behavior.hkx").read_bytes()
        registry=(REG/"MMEFeeding.slr").read_bytes()
        for anim,(key,count) in zip(classic,[("mfbace01",4),("mfbshd01",1)],strict=True):
            scene=pack["scenes"][key]
            self.assertIn(key.encode(),registry)
            ost=data(COMMON/("SKSE/Plugins/OStim/scenes/MMEExtensions/2P/MF/"+anim["id"]+".json"))
            self.assertEqual(ost["actions"],[dict(type="suckingnipples",actor=0,target=1)])
            self.assertEqual([a["intendedSex"] for a in ost["actors"]],["male","female"])
            self.assertEqual([a["type"] for a in anim["actors"]],["Female","Male"])
            self.assertEqual(len(scene["stages"]),count)
            self.assertEqual(len(ost["speeds"]),count)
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
        for s,ids in [(classic,["MMEFeedingAce","MMEFeedingShadowman"]),(plus,["mfbace01","mfbshd01"])]:
            start,recognize=s.split("Bool Function IsBreastfeedingThread")
            self.assertEqual(start.count("MMEFeedingChoice.Draw("),1)
            for id in ids:
                self.assertIn(id,start)
                self.assertIn(id,recognize)
            self.assertIn("MMELog.MasterDiagnostic",start)
        self.assertIn("ValidateScene",plus)
        self.assertIn("ace.Enabled",classic)
        self.assertIn("GetRandomSceneWithActionForActorAndTarget",read(BASE/"MMEOStimIntegration.psc"))
        for root in [ROOT,CHOICES/"ostim-only"]:
            self.assertIn('diagnostic, "scene selected=" + sceneID',read(root/"Source/Scripts/MMEDebug.psc"))
        cfg=ET.parse(ROOT/"fomod/ModuleConfig.xml")
        self.assertIsNotNone(cfg.find(".//requiredInstallFiles/folder[@source='fomod/choices/breastfeeding-scenes']"))
        self.assertIsNotNone(cfg.find(".//plugin[@name='Standard SexLab']/files/folder[@source='fomod/choices/breastfeeding-classic']"))

if __name__=="__main__":
    unittest.main()
