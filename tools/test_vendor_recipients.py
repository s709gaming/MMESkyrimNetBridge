"""Check the actual vendor topics in every language and exercise the menu rules."""
from pathlib import Path
import struct
import unittest

from add_service_completion_fragments import TARGETS, END, packed_string
from localization.common import records, fields
from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "Source/Scripts/MMEVendorRecipients.psc").read_text()
FRAGMENTS = (ROOT / "Source/Scripts/MMEBlacksmithDialogue.psc").read_text()


class VendorRecipients(unittest.TestCase):
    def test_neutral_maid(self):
        from types import SimpleNamespace as NS
        player, cell, faction = object(), object(), object()
        milk = NS(MilkMaidFaction=faction)
        maid = NS(Is3DLoaded=lambda: True, GetParentCell=lambda: cell,
                  GetDistance=lambda other: 0, IsInFaction=lambda group: group is faction)
        ns = dict(Game=NS(GetPlayer=lambda: player),
                  MMEVendorServices=NS(CanUseFittings=lambda a,m: True, Nearby=lambda a: True))
        exec(translate("WearerBlock", "who,vendor,milk", SOURCE), ns)
        self.assertEqual(ns["WearerBlock"](maid, maid, milk), "")
        self.assertNotIn("IsNearbyAlly", SOURCE)
        maid.IsInFaction = lambda group: False
        self.assertIn("Milk Maid", ns["WearerBlock"](maid, maid, milk))
        self.assertEqual(ns["WearerBlock"](player, maid, milk), "")

    def test_mixed_party(self):
        ns = {}
        exec(translate("Merge", "current,maidState", SOURCE), ns)
        for player in range(5):
            for first in range(5):
                for second in range(5):
                    needed = {first, second} & {1, 2}
                    expected = player
                    if needed:
                        needed |= {player} & {1, 2}
                        expected = 4 + sum(needed)
                    self.assertEqual(ns["Merge"](ns["Merge"](player, first), second), expected)

    def test_nearest_three(self):
        ns = {}
        exec(translate("Rank", "distances,distance", SOURCE), ns)
        distances = [0, 99999, 99999, 99999]
        for distance in (40, 25, 60, 85, 30, 10):
            distances.insert(ns["Rank"](distances, distance), distance)
            distances.pop()
        self.assertEqual(distances, [0, 10, 25, 30])
        self.assertEqual(ns["Rank"](distances, 25), 3)

    def test_picker_runs_after_fragment(self):
        queue = FRAGMENTS.split("Function QueueChoice(", 1)[1].split("EndFunction")[0]
        self.assertIn('vendor.SendModEvent("MMEExtensions_FittingChoice", requestType, kind)', queue)
        self.assertNotIn("MMEVendorRecipients.Choose", queue)
        controller = (ROOT / "Source/Scripts/MMEAlertsController.psc").read_text()
        self.assertIn('RegisterForModEvent("MMEExtensions_FittingChoice", "OnFittingChoice")', controller)
        callback = controller.split("Event OnFittingChoice(", 1)[1].split("EndEvent")[0]
        self.assertLess(callback.index('UI.IsMenuOpen("Dialogue Menu")'),
                        callback.index("MMEVendorRecipients.Choose(vendor,"))

    def test_topics(self):
        for lang in ("", "korean", "chinese", "russian"):
            base = ROOT / "fomod/choices" / lang / "core" if lang else ROOT
            plugin = (base / "MMEAlert.esp").read_bytes()
            rows = {}
            for sig, header, body in records(plugin):
                if sig in (b"DIAL", b"INFO"):
                    key = struct.unpack_from("<I", header, 12)[0]
                    self.assertNotIn(key, rows)
                    rows[key] = list(fields(body))
            for i, (local, action) in enumerate(list(TARGETS.items())[:6]):
                with self.subTest(language=lang, action=action):
                    original = rows[0x03000000 + local]
                    picker = rows[0x03000FE3 + i]
                    topic = dict(rows[0x03000000 + local - 2])
                    self.assertEqual(topic[b"TIFC"], struct.pack("<I", 2))
                    vmad = dict(original)[b"VMAD"]
                    before = packed_string(("Fragment_" + action).encode())
                    after = "Fragment_Pick" + action
                    self.assertIn(before, vmad)
                    self.assertIn(packed_string(END), vmad)
                    self.assertEqual(dict(picker)[b"VMAD"],
                                     vmad.replace(before, packed_string(b"Fragment_AskWearer"))
                                     .replace(packed_string(END), packed_string(after.encode())))
                    fragment = FRAGMENTS.split("Function " + after + "(", 1)[1].split("EndFunction")[0]
                    self.assertIn(f"QueueChoice(akSpeakerRef as Actor, {i // 2 + 1}, {i % 2 == 0})", fragment)
                    old = [v for t, v in original if t == b"CTDA"]
                    new = [v for t, v in picker if t == b"CTDA"]
                    self.assertEqual(old[:-1], new[:-2])
                    self.assertEqual(old[-1][4:8], struct.pack("<f", 1 + i % 2))
                    for test, flag, value in zip(new[-2:], (1, 0), (5 + i % 2, 7)):
                        self.assertEqual(test[0], flag)
                        self.assertEqual(test[4:8], struct.pack("<f", value))
                        self.assertEqual(test[8:], old[-1][8:])
                    self.assertNotEqual(dict(original)[b"NAM1"], dict(picker)[b"NAM1"])


if __name__ == "__main__":
    unittest.main()
