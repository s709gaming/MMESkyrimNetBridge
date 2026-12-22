"""Exercise the production converter with the failed tavern ID and uint64 boundaries."""
import json
import unittest
from pathlib import Path
from types import SimpleNamespace

from test_tentacle_tiers import translate

source = (Path(__file__).resolve().parents[1] / "Source/Scripts/MMEShoutBreastfeedingBridge.psc").read_text()
namespace = {"StringUtil": SimpleNamespace(GetLength=len, Find=str.find, Substring=lambda s, i, length: s[i:i + length])}
# Papyrus integer division truncates. All operands here are nonnegative.
exec(translate("NarratorUUIDHex", "decimalID", source).replace(" / ", " // "), namespace)
convert = namespace["NarratorUUIDHex"]

class NarratorID(unittest.TestCase):
    def test_tavern_dispatch(self):
        self.assertEqual(convert("617976264374685724"), "8937E2365AD101C")
        self.assertIn("String narrator = NarratorUUIDHex(renderedID)", source)
        self.assertIn("SkyrimNetApi.DirectNarrationByUUID(fact, narrator)", source)

    def test_one_playful_cue_with_only_the_confirmed_pairs(self):
        data = Path(__file__).resolve().parents[1] / "SKSE/Plugins/StorageUtilData/MMEAlerts/Narration"
        routes = json.loads((data / "ShoutBreastfeeding.json").read_text(encoding="utf8"))["routes"]
        cue = routes["milk_chorus"]["template"]
        for phrase in ("{actor}", "Thu'um", "magic", "breastfeeding party"):
            self.assertIn(phrase, cue)
        self.assertNotIn("Dragonborn", cue)
        calls = []
        enabled = True
        def intro(file, key, token, name):
            self.assertEqual((file, key, token), ("ShoutBreastfeeding", "milk_chorus", "actor"))
            return cue.replace("{actor}", name)
        env = dict(namespace, Game=SimpleNamespace(GetPlayer=lambda: "Ada"),
                   MMEThoughts=SimpleNamespace(ResolveActorName=str),
                   MMEAlertsSkyrimNet=SimpleNamespace(IsShoutPlayerVoiceEnabled=lambda: enabled),
                   MMENarrationText=SimpleNamespace(Text=intro),
                   MMELog=SimpleNamespace(MasterDiagnostic=lambda msg: None),
                   SkyrimNetApi=SimpleNamespace(RenderTemplate=lambda *args: "123", IsVirtualEntity=lambda uid: True,
                                               DirectNarrationByUUID=lambda msg, uid: calls.append(msg) or 0))
        # Papyrus converts the result code to text in the diagnostic line.
        body = translate("NarrateConfirmedPairs", "castID, pairs", source)
        exec(body.replace(' + result', ' + str(result)'), env)
        send = env["NarrateConfirmedPairs"]
        pairs = " Hulda drinks milk from Saadia. Ada drinks milk from Jenassa."
        send("1", "")
        enabled = False
        send("2", pairs)
        enabled = True
        send("3", pairs)
        self.assertEqual(calls, ["[MME Milk Chorus] " + cue.replace("{actor}", "Ada") + pairs])

    def test_exact_through_uint64(self):
        for value in (1, 15, 16, 65535, 65536, 2**32, 2**53 + 1, 2**63, 2**64 - 1):
            self.assertEqual(convert(str(value)), format(value, "X"))

    def test_missing_invalid_and_overflow(self):
        for text in ("", "0", "invalid", "-1", str(2**64), "9" * 21):
            self.assertEqual(convert(text), "")

if __name__ == "__main__":
    unittest.main()
