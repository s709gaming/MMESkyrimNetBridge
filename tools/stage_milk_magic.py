"""Split the verified spell build along the existing installer option boundaries."""
from pathlib import Path
import shutil
import subprocess
import sys

from generate_ostim_only import alerts_controller, alerts_skyrimnet, format_variant

ROOT = Path(__file__).resolve().parents[1]
LANGUAGES = {"ru": "russian", "ko": "korean", "zh-CN": "chinese"}
SHARED = {"MMEExtensionsNative", "MMENarrationDefaults", "MMEChestCurseNarration"}
BACKENDS = {"MMEAlertsController": alerts_controller, "MMEAlertsSkyrimNet": alerts_skyrimnet}


def stage(layer, package, game):
    destination = package / "fomod/choices/milk-magic"
    destination.mkdir(parents=True, exist_ok=False)
    for file in layer.rglob("*"):
        if not file.is_file():
            continue
        relative = file.relative_to(layer)
        choice = "core"
        if relative.parts[0] == "Magelight" or file.stem == "MMEMaidRosterUI":
            choice = "roster"
        elif file.parent.name == "Localization":
            choice = LANGUAGES[file.stem]
        elif file.stem in SHARED or relative.parts[:3] == ("SKSE", "Plugins", "StorageUtilData"):
            # Reuse core declarations and editable narration. A stale build must
            # fail here rather than silently undoing a later change to the base.
            common = package / relative
            if file.suffix == ".pex":
                if not common.is_file():
                    raise FileNotFoundError(common)
            elif common.read_bytes() != file.read_bytes():
                raise ValueError(f"Shared release input differs: {relative}")
            continue
        out = destination / choice / relative
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(file, out)

    guide = destination / "core/Docs/Milk Magic.md"
    guide.parent.mkdir()
    shutil.copyfile(ROOT / "docs/Milk Magic.md", guide)

    # Both features replace the same two scripts. Apply the backend edits on
    # top of Milk Magic, using the same isolated imports as Build-OStimOnly.
    combined = destination / "ostim-only"
    source, output = combined / "Source/Scripts", combined / "Scripts"
    source.mkdir(parents=True)
    output.mkdir()
    backend = package / "fomod/choices/ostim-only/Source/Scripts"
    core = destination / "core/Source/Scripts"
    cache = ROOT / "build/diagnostics"
    sdk = cache / (cache / "current-ostim-imports.txt").read_text().strip()
    if not (sdk / "Actor.psc").is_file():
        raise FileNotFoundError("Run Build-OStimOnly before staging Milk Magic")
    imports = [source, backend, core, package / "Source/Scripts", ROOT / "tools/skyrimnet-sdk", sdk]
    for name, transform in BACKENDS.items():
        script = name + ".psc"
        original = (package / "Source/Scripts" / script).read_text(encoding="utf-8-sig")
        if format_variant(transform(original)) != (backend / script).read_text(encoding="utf-8-sig"):
            raise ValueError(f"Outdated OStim-only build: {script}")
        text = format_variant(transform((core / script).read_text(encoding="utf-8-sig")))
        (source / script).write_text(text, encoding="utf-8")
    for script in sorted(source.glob("*.psc")):
        subprocess.run([game / "Papyrus Compiler/PapyrusCompiler.exe", script,
                        "-f=" + str(game / "Data/Source/Scripts/TESV_Papyrus_Flags.flg"),
                        "-i=" + ";".join(map(str, imports)), "-o=" + str(output)],
                       cwd=output, check=True)
        if not (output / (script.stem + ".pex")).is_file():
            raise RuntimeError(f"No compiled output for {script.name}")


if __name__ == "__main__":
    stage(*(Path(arg).resolve() for arg in sys.argv[1:]))
