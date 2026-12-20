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
        cell, world = object(), object()
        def actor(registered, location):
            return NS(Is3DLoaded=lambda: True, GetParentCell=lambda: location, GetWorldSpace=lambda:world,
                      GetDistance=lambda other:364.31, IsInFaction=lambda f:registered and f=="maid")
        player, vendor = actor(False,cell), actor(True,cell)
        milk = NS(MilkMaidFaction="maid",MilkSlaveFaction="slave")
        ns = dict(Game=NS(GetPlayer=lambda: player), MMEState=NS(Role=lambda *_:"maid"))
        exec(translate("CanUseFittings","wearer,milk",(ROOT/"Source/Scripts/MMEVendorServices.psc").read_text()),ns)
        ns["MMEVendorServices"]=NS(CanUseFittings=ns["CanUseFittings"], Nearby=lambda a:True)
        exec(translate("WearerBlock", "who,vendor,milk", SOURCE), ns)
        check=lambda who:ns["WearerBlock"](who,vendor,milk)
        self.assertEqual(check(vendor),"")
        self.assertIn("Milk Maid",check(player))
        maid=actor(True,object())
        self.assertEqual(check(maid),"")
        maid.GetWorldSpace=lambda:None
        self.assertIn("closer",check(maid))
        ns["MMEState"].Role=lambda *_:"markers_only"
        self.assertIn("Milk Maid",check(vendor))

    def test_only_refresh_empty_preview_when_a_distant_maid_arrives(self):
        from types import SimpleNamespace as NS
        player = object()
        maid = NS(Is3DLoaded=lambda: True)
        distances = {id(maid): 4400}
        vendor = NS(GetDistance=lambda who: distances[id(who)])
        milk = NS(MilkMaid=[player, None, maid])
        ns = dict(Game=NS(GetPlayer=lambda: player), MMEState=NS(Milk=lambda: milk))
        exec(translate("MaidArrived", "vendor,choices", SOURCE), ns)
        arrived = ns["MaidArrived"]
        pending = [1, 0, 0, 0, 0]
        self.assertFalse(arrived(vendor, pending))
        distances[id(maid)] = 382
        self.assertTrue(arrived(vendor, pending))
        maid.Is3DLoaded = lambda: False
        self.assertFalse(arrived(vendor, pending))
        ns["MMEState"] = None  # A complete list never touches the roster again.
        for ready in ([2, 0, 0, 0, 0], [0] * 5, [1, 0, 0, 0, 5], [1, 2, 0, 0, 0]):
            self.assertFalse(arrived(vendor, ready))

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

    def test_nearest_first_without_duplicate_wearers(self):
        native = (ROOT / "src/FittingReply.cpp").read_text().split(" Wearers(", 1)[1]
        self.assertIn("std::stable_sort", native)
        self.assertIn("seen{player}", native)
        self.assertIn("!seen.insert(actor).second", native)
        self.assertIn("MMEExtensionsNative.NearbyWearers", SOURCE)
        self.assertIn("who.GetWornForm(0x4) == worn[i]", SOURCE)

    def test_greeting_publishes_one_speakers_choices_before_parent(self):
        controller = (ROOT / "Source/Scripts/MMEAlertsController.psc").read_text()
        prepare = controller.split("Function PrepareFittings(", 1)[1].split("EndFunction")[0]
        self.assertIn("session == fittingSession && vendor == Game.GetDialogueTarget()", prepare)
        take = controller.split("Function TakeFittings(", 1)[1].split("EndFunction")[0]
        self.assertIn("vendor == preparedVendor && vendor == Game.GetDialogueTarget()", take)
        self.assertLess(take.index("ClearFittings()"), take.index("Return choices"))
        clear = controller.split("Function ClearFittings()", 1)[1].split("EndFunction")[0]
        self.assertIn("preparedVendor = None", clear)
        self.assertNotIn("preparedFittings = None", clear)
        for event in ("OnMenuOpen", "OnMenuClose"):
            body = controller.split(f"Event {event}(", 1)[1].split("EndEvent")[0]
            self.assertIn("ClearFittings()", body)
        greeting = FRAGMENTS.split("Function Fragment_RefreshBlacksmithArmorState(", 1)[1].split("EndFunction")[0]
        self.assertEqual(greeting.count("Parent.Fragment_00("), 1)
        before = greeting.split("Parent.Fragment_00(")[0]
        for kind in range(1, 5):
            self.assertIn(f"choices[{kind}])", before)

    def test_picker_runs_after_fragment(self):
        queue = FRAGMENTS.split("Function QueueChoice(", 1)[1].split("EndFunction")[0]
        self.assertIn('vendor.SendModEvent("MMEExtensions_FittingChoice", requestType, kind)', queue)
        self.assertNotIn("MMEVendorRecipients.Choose", queue)
        controller = (ROOT / "Source/Scripts/MMEAlertsController.psc").read_text()
        self.assertIn('RegisterForModEvent("MMEExtensions_FittingChoice", "OnFittingChoice")', controller)
        callback = controller.split("Event OnFittingChoice(", 1)[1].split("EndEvent")[0]
        self.assertLess(callback.index('UI.IsMenuOpen("Dialogue Menu")'),
                        callback.index("MMEVendorRecipients.Choose(vendor,"))

    def test_spoken_wearer_and_retry(self):
        from types import SimpleNamespace as NS
        player, maid = object(), NS(GetDisplayName=lambda: "Hulda")
        said, prepared = [], []
        vendor = NS(Is3DLoaded=lambda: True, IsDead=lambda: False, IsInCombat=lambda: False, Say=said.append)
        native = NS(FittingReplyUnread=lambda ticket: False,
                    PrepareFittingReply=lambda topic, name: prepared.append((topic, name)) or 1)
        ns = dict(Game=NS(GetPlayer=lambda: player, GetFormFromFile=lambda key, plugin: key),
                  MMEExtensionsNative=native, Utility=NS(Wait=lambda seconds: None),
                  UI=NS(IsMenuOpen=lambda menu: False))
        source = "\n".join(line for line in SOURCE.splitlines() if "MMELog." not in line)
        source = source.replace("Topic response =", "response =").replace(" as Topic", "")
        state = {}
        ns["StorageUtil"] = NS(GetIntValue=lambda a,k,d:state.get(k,d), SetIntValue=lambda a,k,v:state.update({k:v}))
        source = source.replace("(!alternate) as Int", "int(not alternate)")
        exec(translate("Retry", "vendor,response,ticket", source), ns)
        ns["QueueRetry"] = ns["Retry"]
        exec(translate("Speak", "vendor,wearer,route", source), ns)
        for route, topic in enumerate((0xFB3, 0xFB9, 0xFBF, 0xFC5, 0xFCB, 0xFD1, 0xF82, 0xF88), 1):
            for wearer, offset, name in ((player, 0, ""), (vendor, 2, ""), (maid, 4, "Hulda")):
                state.clear()
                ns["Speak"](vendor, wearer, route)
                self.assertEqual(prepared.pop(), (topic + offset, name))
                self.assertEqual(said, [topic + offset])
                said.clear()

        for _ in range(3):
            ns["Speak"](vendor, maid, 7)
        self.assertEqual(said, [0xF86, 0xF7C, 0xF86])
        said.clear()
        native.FittingReplyUnread = lambda ticket: True
        ns["Speak"](vendor, maid, 1)
        self.assertEqual(said, [0xFB7, 0xFB7])
        said.clear()
        native.PrepareFittingReply = lambda topic, name: -1
        ns["Speak"](vendor, maid, 1)
        self.assertFalse(said)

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
            routes = list(TARGETS.items())[:6] + [(0x8A4,"InstallDwemerAttachment"),(0x8A6,"RemoveDwemerAttachment")]
            for i, (local, action) in enumerate(routes):
                with self.subTest(language=lang, action=action):
                    first = 0x03000FB4 + i * 6 if i < 6 else 0x03000F83 + (i - 6) * 6
                    replies = []
                    for offset in (0, 2, 4):
                        line = dict(rows[first + offset])[b"NAM1"].rstrip(b"\0").decode("utf-8")
                        self.assertTrue(line.strip())
                        self.assertNotRegex(line.lower(), r"<alias=|\{actor\}")
                        replies.append(line)
                    if not lang:
                        player, artisan, other = replies
                        self.assertRegex(player.lower(), r"\byou(r)?\b")
                        self.assertRegex(artisan.lower(), r"\b(i|me|my|myself)\b")
                        self.assertNotRegex(artisan.lower(), r"\b(her|you|your)\b")
                        self.assertRegex(other.lower(), r"\b(she|her)\b")
                    if i == 6:
                        for j, alt in enumerate((0x03000F79, 0x03000F7B, 0x03000F7D)):
                            line = dict(rows[alt])[b"NAM1"].rstrip(b"\0").decode("utf-8")
                            self.assertTrue(line.strip())
                            self.assertNotEqual(line, replies[j])
                    original = rows[0x03000000 + local]
                    picker = rows[(0x03000FE3 + i if i < 6 else 0x03000F80 + i - 6)]
                    self.assertEqual(dict(original)[b"RNAM"],dict(picker)[b"RNAM"])
                    topic = dict(rows[0x03000000 + local - (1 if i >= 6 else 2)])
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
