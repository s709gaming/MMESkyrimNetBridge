"""Reuse identical isolated Papyrus SDK files across builds."""
import argparse
import hashlib
import re
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FORBIDDEN = re.compile(rb"\b(?:SexLabFramework|ssl\w+|SexLabUtil|SexlabRegistry|SexLabThread)\b", re.I)


def prepare(folders, variants, cache, overrides):
    files = {}
    excluded = {p.name.lower() for p in variants.glob("*.psc")}
    for folder in folders:
        for src in folder.glob("*.psc"):
            key = src.name.lower()
            if key in files or key in excluded or key.startswith(("sexlab", "ssl")):
                continue
            data = src.read_bytes()
            if not FORBIDDEN.search(re.sub(rb";[^\r\n]*", b"", data)):
                files[key] = src.name, data
    for src in overrides:
        files[src.name.lower()] = src.name, src.read_bytes()
    if "actor.psc" not in files:
        raise ValueError("Isolated SDK is missing Actor.psc")

    digest = hashlib.sha256()
    for key, (_, data) in sorted(files.items()):
        digest.update(key.encode() + b"\0" + hashlib.sha256(data).digest())
    cache.mkdir(exist_ok=True, parents=True)
    target = cache / ("ostim-only-imports-" + digest.hexdigest())
    if not target.is_dir():
        with tempfile.TemporaryDirectory(dir=cache) as tmp:
            staging = Path(tmp) / "imports"
            staging.mkdir()
            for name, data in files.values():
                (staging / name).write_bytes(data)
            try:
                staging.rename(target)
            except OSError:
                if not target.is_dir():
                    raise
    with tempfile.NamedTemporaryFile(dir=cache, delete=False, mode="w", encoding="ascii") as pointer:
        pointer.write(target.name)
    Path(pointer.name).replace(cache / "current-ostim-imports.txt")
    return target


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("variants", type=Path)
    parser.add_argument("cache", type=Path)
    parser.add_argument("folders", nargs="+", type=Path)
    args = parser.parse_args()
    common = ROOT / "Source/Scripts"
    overrides = [*sorted((ROOT / "tools/ostim-sdk").glob("*.psc")),
                 common / "MMEExtensionsNative.psc", common / "MMENarrationOverrides.psc"]
    print(prepare(args.folders, args.variants, args.cache, overrides))
