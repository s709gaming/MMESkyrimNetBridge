"""Import only the animation set from a private copy of Chajapa's Elsie 3.4 SE."""
import os
from pathlib import Path
import re
import shutil

CHARACTER = Path("Meshes/actors/character")
FOLDER = CHARACTER / "animations/CP_Elsie"
MANIFEST = FOLDER / "FNIS_CP_Elsie_List.txt"
BEHAVIOR = CHARACTER / "behaviors/FNIS_CP_Elsie_Behavior.hkx"


def animation_files(root):
    lines = (root/MANIFEST).read_text(encoding="latin1").splitlines()
    behavior = (root/BEHAVIOR).read_bytes()
    files = {BEHAVIOR}
    loops = set()
    for line in lines:
        entry = line.partition("'")[0].strip()
        if not entry or entry == "Version V6.1":
            continue
        match = re.fullmatch(r"b\s+(?:(-h|-a)\s+)?(ELV\w+)\s+(\w+\.hkx)", entry)
        if not match:
            raise ValueError("Expected Elsie 3.4 SE solo pose list")
        flag, event, clip = match.groups()
        files.add(FOLDER / clip)
        if flag != "-a":
            if event.encode() not in behavior or clip.encode() not in behavior:
                raise ValueError(f"Missing Elsie pose binding for {event}")
            loops.add(event)
    # Preserve the original list, including the two redress clips it registers.
    if len(loops) != 19 or len(files) != 22:
        raise ValueError("Incomplete Elsie 3.4 SE animation set")
    for file in files:
        with (root/file).open("rb") as stream:
            header = stream.read(17)
        if header[:8] != bytes.fromhex("57e0e05710c0c010") or header[16:17] != b"\x08":
            raise ValueError(f"Expected a 64-bit Skyrim animation in {file}")
    return files


def import_poses(data, out):
    configured = os.environ.get("MME_ELSIE_ROOT")
    source = Path(configured) if configured else data
    if configured == "off" or (not configured and not (source/MANIFEST).exists()):
        if (out/MANIFEST).exists():
            raise ValueError("Stale Elsie animations. Use a clean test output.")
        return
    files = animation_files(source)
    for file in files | {MANIFEST}:
        (out/file).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source/file, out/file)
    print("Included private Elsie 3.4 SE pose set (Chajapa). No Elsie plugin required.")
