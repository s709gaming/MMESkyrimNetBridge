"""Verify the selected backend's source and compiled files in a player ZIP."""
import hashlib
import json
import re
import subprocess
import tempfile
from pathlib import Path, PurePosixPath

BASE = "fomod/choices/ostim-only/"

def canonical_assembly(text):
    """Ignore build metadata and unordered declarations. Keep parameters and code in order."""
    text = re.sub(r"(?m)^\t\.(modifyTime|compileTime|user|computer) .*\n", "", text)
    # The assembler numbers jump labels across functions in its own output order.
    # Rename definitions and references together, leaving string literals alone.
    def normalize_code(code):
        labels = {}
        def relabel(match):
            prefix, name = match.groups()
            return prefix + "_label" + str(labels.setdefault(name, len(labels)))
        return re.sub(r"(?m)^(\t+(?:Jump(?:[TF] [^ \n]+)? )?)(_label\d+)[ ]*(?=:|;|$)", relabel, code[0])
    text = re.sub(r"(?ms)^\t+\.code\n.*?^\t+\.endCode", normalize_code, text)
    for kind in ("flag", "local", "variable", "property", "function", "state"):
        if kind in ("flag", "local"):
            item = rf"^\t+\.{kind} [^\n]*\n"
        else:
            item = rf"^\t+\.{kind} .*?^\t+\.end{kind.title()}\n"
        def ordered(match):
            return "".join(sorted(re.findall(item, match[0], re.M | re.S)))
        text = re.sub("(?:" + item + ")+", ordered, text, flags=re.M | re.S)
    if ".objectTable\n" not in text or ".endObjectTable" not in text:
        raise ValueError("Missing disassembly")
    return text


def compare_pex(path, local, published):
    """An existing ZIP may predate a rebuild. Require the same disassembled instructions."""
    from build_paths import assembler
    stem = PurePosixPath(path).stem
    if not re.fullmatch(r"\w+", stem):
        raise ValueError("Invalid script name")
    program = assembler()

    def disassemble(data):
        with tempfile.TemporaryDirectory(prefix="MME-pair-") as folder:
            (Path(folder) / (stem + ".pex")).write_bytes(data)
            subprocess.run([str(program), stem, "-D", "-Q"], cwd=folder, check=True, timeout=30)
            return canonical_assembly((Path(folder) / (stem + ".disassemble.pas")).read_text(
                encoding="utf-8-sig"))
    if disassemble(local) != disassemble(published):
        raise ValueError("Instructions differ from local build: " + path)


def verify_payload(archive, project, path, differences=None):
    data = archive.read(path)
    local = (project / path).read_bytes()
    if local == data:
        return
    generated = path.startswith((BASE + "Scripts/", "fomod/choices/maid-roster-ui/Scripts/"))
    if differences is None or not generated or not path.endswith(".pex"):
        raise ValueError("File differs from build input " + path)
    compare_pex(path, local, data)
    differences.append(path)


def verify_ostim_pairs(archive, project, *, published_differences=None):
    """Builds require identical inputs. An installed release can have older generated PEX files."""

    manifest = json.loads(archive.read(BASE + "BuildManifest.json").decode("utf-8-sig"))
    pairs = manifest["pairs"]
    names = [row["script"].casefold() for row in pairs]
    sources = {PurePosixPath(path).stem.casefold() for path in archive.namelist()
               if path.startswith(BASE + "Source/Scripts/") and path.lower().endswith(".psc")}
    compiled = {PurePosixPath(path).stem.casefold() for path in archive.namelist()
                if path.startswith(BASE + "Scripts/") and path.lower().endswith(".pex")}
    if not sources or compiled != sources or len(names) != len(sources) or set(names) != sources:
        raise ValueError("OStim manifest does not cover every packaged source exactly once")
    if any(not re.fullmatch(r"\w+", name) for name in names):
        raise ValueError("Unexpected OStim script name")
    for row in pairs:
        for folder, extension, key in (("Scripts", ".pex", "compiledSHA256"),
                                       ("Source/Scripts", ".psc", "sourceSHA256")):
            path = BASE + folder + "/" + row["script"] + extension
            data = archive.read(path)
            if hashlib.sha256(data).hexdigest() != row[key].lower():
                raise ValueError("OStim manifest hash mismatch for " + path)
            verify_payload(archive, project, path, published_differences)
    for path, key in ((BASE + "MilkModNEW.esp", "pluginSHA256"), ("MMEAlert.esp", "dialoguePluginSHA256")):
        if hashlib.sha256(archive.read(path)).hexdigest() != manifest[key].lower():
            raise ValueError("OStim manifest hash mismatch for " + path)
    return len(pairs)
