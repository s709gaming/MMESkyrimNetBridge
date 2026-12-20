"""Check the development-only MCM preview against installed Elsie files."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[3]


def check(source, data):
    # Check the solo loops against the installed Elsie 3.4 list, including filenames.
    folder = data / "meshes/actors/character/animations/CP_Elsie"
    manifest = (folder / "FNIS_CP_Elsie_List.txt").read_text(encoding="latin1")
    pairs = re.findall(r"^b\s+(?:-h\s+)?(ELV\w+)\s+(\w+\.hkx)", manifest, re.M)
    names = re.findall(r'names\[(\d+)\] = "(ELV\w+)"', source)
    expected = sorted((event for event, clip in pairs), key=str.casefold)
    assert len(set(expected)) == len(pairs) == 19
    assert names == [(str(i), name) for i, name in enumerate(expected)]
    behavior = (folder.parents[1] / "behaviors/FNIS_CP_Elsie_Behavior.hkx").read_bytes()
    for name, clip in pairs:
        assert clip == (name if name.startswith("ELVHorny") else name[3:]) + ".hkx"
        assert (folder / clip).is_file() and name.encode() in behavior, name
    print("Checked 19 alphabetized solo poses, files and animation names.")


if __name__ == "__main__":
    check((ROOT / "Source/Scripts/MMEPosePreview.psc").read_text(encoding="utf8"), Path(sys.argv[1]))
