"""Build a local DW NG 2.0.6 overlay. Never edit or package the original mod."""
import argparse
import hashlib
from pathlib import Path
import re
import subprocess
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED

from build_paths import ROOT, game_root

SOURCE = "67c463081328153219328d5740630f64e3d64ab0525ecdd9001654064b515eb4"
BYTECODE = "1dca3cf5cdbc1f265fc32f100a497740c98e13bebbcef765f16e2cda9886e480"


def patch(source):
    # P+ emits a scene notification for the entire cast, followed by the
    # individual notification for the actor who actually reached climax.
    start = source.index("Event OnSexLabOrgasm(")
    end = source.index("endEvent", start)
    legacy = source[start:end]
    call = "Orgasm(actors[idx], _args)"
    signature = "Function Orgasm(Actor akActor, String _args)"
    guard = "if processMilk &&"
    if legacy.count(call) != 1 or source.count(signature) != 1 or source.count(guard) != 1:
        raise ValueError("Unknown DW event structure")
    legacy = legacy.replace("int idx = 0", "bool legacyMilk = SexLab.GetVersion() < 0x02000000\n      int idx = 0")
    legacy = legacy.replace(call, "MMEProcessOrgasm(actors[idx], _args, legacyMilk)")
    source = source[:start] + legacy + source[end:]
    source = source.replace(signature, signature + """
  MMEProcessOrgasm(akActor, _args, True)
EndFunction

; On SexLab P+ only the individual callback owns milk. Keep other effects.
Function MMEProcessOrgasm(Actor akActor, String _args, Bool allowMilk)""")
    return source.replace(guard, "if allowMilk && processMilk &&")


# Compiler declarations only. None are installed or added to the archive.
IMPORTS = {
    "DW_SLA": "extends Quest\nInt Function GetActorArousal(Actor a) Native",
    "DW_DDi": "extends Quest\nBool Function IsWearingDDChastityBra(Actor a) Native",
    "DW_Appr2": "\nInt Function GetVaginalWearState0to10(Actor a, Quest q) Global Native",
    "TNG_PapyrusUtil": "\nInt Function GetActorSize(Actor a) Global Native",
    "OActor": """
Bool Function IsInOStim(Actor a) Global Native
Int Function GetTimesClimaxed(Actor a) Global Native
Int Function GetSceneID(Actor a) Global Native""",
    "OThread": """
Actor[] Function GetActors(Int id) Global Native
String Function GetScene(Int id) Global Native""",
    "OMetadata": "\nInt Function FindActionForTarget(String id, Int pos, String kind) Global Native",
    "SexLabFramework": """extends Quest
Int Function GetVersion() Native
Actor[] Function HookActors(String args) Native
sslBaseAnimation Function HookAnimation(String args) Native
sslThreadController Function GetController(Int id) Native
sslSystemConfig Property Config Auto""",
    "sslBaseAnimation": "extends ReferenceAlias\nBool Function HasTag(String tag) Native",
    "sslThreadController": "extends Quest\nBool Property HasPlayer Auto",
    "sslSystemConfig": "extends Quest\nBool Property UseStrapons Auto",
}


def build(dw):
    scripts = dw / "Scripts"
    raw = (scripts / "Source/DW_SL.psc").read_bytes()
    compiled = (scripts / "DW_SL.pex").read_bytes()
    if hashlib.sha256(raw).hexdigest() != SOURCE or hashlib.sha256(compiled).hexdigest() != BYTECODE:
        raise ValueError("Expected unmodified DW NG 2.0.6 scripts. Review this version before patching.")
    code = patch(raw.decode("utf-8-sig").replace("\r\n", "\n"))
    core = (scripts / "Source/DW_CORE.psc").read_text(encoding="utf-8-sig")
    properties = re.findall(r"(?im)^(\w+ Property (\w+)).*?\bAuto\b", core)
    declarations = [line + " Auto" for line, name in properties if "CORE." + name in code]
    declarations.extend(line + " Native" for line in re.findall(
        r"(?im)^((?:\w+ )?Function (?:GetActorName|GetGender|GetNPCEffectState|GetSOS|IsAVirgin|Log)\(.*?\))", core))
    game = game_root()
    flags = game / "Data/Source/Scripts/TESV_Papyrus_Flags.flg"
    output = ROOT / "build/dw-pplus/MME Extensions - DW NG 2.0.6 PPlus.zip"
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as scratch:
        folder = Path(scratch)
        for name, stub in {**IMPORTS, "DW_CORE": "extends Quest\n" + "\n".join(declarations)}.items():
            (folder / (name + ".psc")).write_text(f"Scriptname {name} {stub}\n", encoding="utf-8")
        (folder / "DW_SL.psc").write_text(code, encoding="utf-8")
        imports = f"{folder};{game}/Data/Scripts/Source;{game}/Data/Source/Scripts"
        subprocess.run([game / "Papyrus Compiler/PapyrusCompiler.exe", "DW_SL.psc",
                        f"-i={imports}", f"-o={folder}", f"-f={flags}"], cwd=folder, check=True)
        with ZipFile(output, "w", ZIP_DEFLATED) as archive:
            archive.write(folder / "DW_SL.pex", "Scripts/DW_SL.pex")
            archive.write(folder / "DW_SL.psc", "Scripts/Source/DW_SL.psc")
    return output


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dw", type=Path, help="Installed Dripping When Aroused NG folder")
    print(build(parser.parse_args().dw))
