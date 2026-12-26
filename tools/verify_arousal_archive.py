"""Verify the complete, mandatory FNIS arousal set before replacing a release ZIP."""
from pathlib import Path
import re
import sys
from zipfile import ZipFile

SOURCE = Path(__file__).resolve().parents[1] / "assets/animations"
BASE = "meshes/actors/character"
ANIMS = f"{BASE}/animations/MMEExtensionsArousal"
GRAPH = f"{BASE}/behaviors/FNIS_MMEExtensionsArousal_Behavior.hkx"
LIST = f"{ANIMS}/FNIS_MMEExtensionsArousal_List.txt"


def verify(archive):
    with ZipFile(archive) as package:
        files = {}
        for name in package.namelist():
            files.setdefault(name.replace("\\", "/").lower(), []).append(name)

        def asset(path, source):
            matches = files.get(path.lower(), [])
            if len(matches) != 1:
                raise ValueError(f"Expected one base-install {path}, found {len(matches)}")
            data = package.read(matches[0])
            if not data or data != source.read_bytes():
                raise ValueError(f"Missing or stale payload for {path}")
            return data

        graph = asset(GRAPH, SOURCE / Path(GRAPH).name)
        if not graph.startswith(bytes.fromhex("57e0e05710c0c010")) or graph[16:18] != b"\x08\x01":
            raise ValueError(f"Expected a 64-bit little-endian Havok graph at {GRAPH}")
        rows = asset(LIST, SOURCE / Path(LIST).name).decode("ascii").splitlines()
        bindings = [tuple(line.split()) for line in rows if line.strip()]
        # FNIS emits one exact event and one clip path per basic animation.
        # Match entire strings so *_MG or *_IsActive cannot mask a missing event.
        strings = set(graph.split(b"\0"))
        expected = []
        for sex, levels in (("female", 3), ("male", 2)):
            for level in range(1, levels + 1):
                event = f"MMEExt_Arousal_{sex[0].upper()}_L{level}"
                clip = f"{sex}ArousedLevel{level}.hkx"
                expected.append(("b", event, clip))
                asset(f"{ANIMS}/{clip}", SOURCE / f"{sex} aroused" / clip)
                for symbol in (event, f"Animations\\MMEExtensionsArousal\\{clip}"):
                    if symbol.encode("ascii") not in strings:
                        raise ValueError(f"{GRAPH} lacks {symbol}. Regenerate with FNIS for Modders.")
        if bindings != expected:
            raise ValueError(f"Unexpected event or clip mapping in {LIST}")


if __name__ == "__main__":
    try:
        verify(sys.argv[1])
    except ValueError as error:
        raise SystemExit(str(error))
    print("Verified base arousal graph, FNIS list and five animation bindings.")
