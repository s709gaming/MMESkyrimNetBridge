"""Exercise the Papyrus rolls and facing math without a running game."""
from pathlib import Path
from types import SimpleNamespace
from test_tentacle_tiers import translate

scripts = Path(__file__).resolve().parents[1] / "Source/Scripts"
source = (scripts / "MMEPatronPoses.psc").read_text(encoding="utf-8-sig")
ns = {}
for name, args in [("Pick", "special,previous,roll"), ("Draw", "special,previous"),
                   ("Heading", "current,offset,reverse"), ("Backward", "pose"),
                   ("Clip", "pose"), ("Opening", ""), ("FollowUp", "service,previous"),
                   ("InstalledEvent", "pose")]:
    exec(translate(name, args, source), ns)

clips = "AintICute AintIHot HandsBehindPose HelloMaster LikeMyBody Spankme1 Crawling CrawlShowPuss KneelButtUp KneelButtUp2 LayShowPussy LyingBackLegsSpread ShowYourButt Spankme7".split()
ns["JsonUtil"] = SimpleNamespace(GetIntValue=lambda *args: enabled)
ns["MiscUtil"] = SimpleNamespace(FileExists=lambda path: missing not in path)
enabled = 1
for pose, clip in enumerate(clips, 1):
    reverse = pose in (6, 8, 9, 10, 13, 14)
    assert ns["Backward"](pose) == reverse
    for missing in ("behaviors/", "animations/", "nothing"):
        assert ns["InstalledEvent"](pose) == ("ELV" + clip if missing == "nothing" else "")
    for yaw in range(360):
        for offset in (-180, -45, 0, 45, 180):
            assert ns["Heading"](yaw, offset, reverse) == (yaw + offset + 180 * reverse) % 360

def draws(action, expected):
    results = []
    for roll in range(len(expected)):
        def random_int(low, high):
            assert (low, high) == (0, len(expected) - 1)
            return roll
        ns["Utility"] = SimpleNamespace(RandomInt=random_int)
        results.append(action())
    assert set(results) == expected

ordinary = set(range(1, 6))
assert not any(ns["Backward"](pose) for pose in ordinary)
draws(ns["Opening"], ordinary)
for previous in ordinary:
    for service in ("feed", "show", "sex"):
        pool = set(range(6, 15)) if service == "sex" else ordinary
        draws(lambda: ns["FollowUp"](service, previous), pool - {previous})
enabled = 0
assert ns["Opening"]() == 3
assert ns["FollowUp"]("sex", 3) == 2
assert ns["FollowUp"]("show", 2) == 3
# Skyrim's two stock idles must stay distinct even on a dialogue click.
controller = (scripts / "MMEPatronEncounterController.psc").read_text(encoding="utf-8-sig")
click = controller.split("Function RequestClickedOffer(", 1)[1].split("EndFunction", 1)[0]
offer = controller.split("Function PlayOfferPose(", 1)[1].split("EndFunction", 1)[0]
assert "0x0B240A" in click
assert offer.index("0x0B240A") < offer.rindex("If turn == 2") < offer.index("0x03EA32")
print("Patron pose pools, repeats, optional files, settings and facing passed.")
