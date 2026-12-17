"""Build the temporary preview separately. Never patch the player MCM in place."""
from pathlib import Path
import re
import subprocess
import sys
from zipfile import ZipFile, ZIP_DEFLATED

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
OUT = ROOT / "build/pose-qa"
STAGE = OUT / "package"
SRC = STAGE / "Source/Scripts"
PEX = STAGE / "Scripts"


def insert(text, marker, replacement):
    if text.count(marker) != 1:
        raise ValueError(f"Check the MCM before applying the preview at {marker!r}")
    return text.replace(marker, replacement)


def menu():
    text = (ROOT / "Source/Scripts/MMEAlertsMCM.psc").read_text(encoding="utf-8-sig")
    header = '        AddHeaderOption(MMELocalization.Text("Development"))'
    text = insert(text, '    If MMEDevQuickStart.Enabled()\n' + header,
                  "    SetCursorPosition(1)\n" + header[4:] + '\n    DrawPosePreview()\n    If MMEDevQuickStart.Enabled()')
    text = insert(text, 'Function ResetActionRequests()\n',
                  'Function ResetActionRequests()\n    ClearPosePreview()\n')
    text = insert(text, 'Event OnConfigClose()\n', '''Event OnConfigClose()
    If previewQueued
        RegisterForModEvent("MME_TestElsiePoses", "OnPosePreview")
        SendModEvent("MME_TestElsiePoses", PreviewOwner)
    EndIf
''')
    return text + "\n" + (HERE / "menu.inc").read_text()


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


def build(data):
    SRC.mkdir(parents=True, exist_ok=True)
    PEX.mkdir(parents=True, exist_ok=True)
    preview = (HERE / "MMEPosePreview.psc").read_text()
    check(preview, data)
    imports = [SRC, ROOT / "Source/Scripts"]
    imports += [ROOT / "tools" / (name + "-sdk") for name in
                ("skyui", "mme", "ostim", "omania", "arousal", "skyrimnet")]
    imports += [data / "Scripts/Source", data / "Source/Scripts"]
    scripts = {"MMEPosePreview": preview, "MMEAlertsMCM": menu()}
    for name, text in scripts.items():
        (SRC / (name + ".psc")).write_text(text, encoding="utf-8")
    for name in scripts:
        subprocess.run([data.parent / "Papyrus Compiler/PapyrusCompiler.exe", name + ".psc",
                        f"-f={data}/Source/Scripts/TESV_Papyrus_Flags.flg",
                        "-i=" + ";".join(map(str, imports)), f"-o={PEX}"], check=True)
    with ZipFile(OUT / "Temporary Elsie Pose Preview.zip", "w", ZIP_DEFLATED) as z:
        for name in scripts:
            for file in (SRC / (name + ".psc"), PEX / (name + ".pex")):
                z.write(file, file.relative_to(STAGE))


if __name__ == "__main__":
    build(Path(sys.argv[1]))
