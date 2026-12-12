"""Verify the selected backend's source and compiled files in a player ZIP."""
import hashlib
import json
from pathlib import PurePosixPath

BASE = "fomod/choices/ostim-only/"

def verify_ostim_pairs(archive, project):
    manifest = json.loads(archive.read(BASE + "BuildManifest.json").decode("utf-8-sig"))
    pairs = manifest["pairs"]
    names = [row["script"].casefold() for row in pairs]
    sources = {PurePosixPath(path).stem.casefold() for path in archive.namelist()
               if path.startswith(BASE + "Source/Scripts/") and path.lower().endswith(".psc")}
    compiled = {PurePosixPath(path).stem.casefold() for path in archive.namelist()
                if path.startswith(BASE + "Scripts/") and path.lower().endswith(".pex")}
    if not sources or compiled != sources or len(names) != len(sources) or set(names) != sources:
        raise ValueError("OStim manifest does not cover every packaged source exactly once")
    for row in pairs:
        for folder, extension, key in (("Scripts", ".pex", "compiledSHA256"),
                                       ("Source/Scripts", ".psc", "sourceSHA256")):
            path = BASE + folder + "/" + row["script"] + extension
            data = archive.read(path)
            if hashlib.sha256(data).hexdigest() != row[key].lower():
                raise ValueError("OStim manifest hash mismatch for " + path)
            if (project / path).read_bytes() != data:
                raise ValueError("OStim file differs from build input " + path)
    for path, key in ((BASE + "MilkModNEW.esp", "pluginSHA256"), ("MMEAlert.esp", "dialoguePluginSHA256")):
        if hashlib.sha256(archive.read(path)).hexdigest() != manifest[key].lower():
            raise ValueError("OStim manifest hash mismatch for " + path)
    return len(pairs)
