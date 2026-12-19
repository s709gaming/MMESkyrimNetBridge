"""Stage optional author files outside every FOMOD install path."""
from pathlib import Path
import argparse
import re
from xml.etree import ElementTree
import zipfile

ROOT = Path(__file__).resolve().parents[1]
API = Path("Source/Scripts/MMEExtensionsAPI.psc")


def declarations(source):
    lines = ["Scriptname MMEExtensionsAPI Hidden", "",
             "; Compiler reference only. Never compile or install this copy.", ""]
    comments = []
    count = 0
    for line in source.splitlines():
        if line.startswith(";"):
            comments.append(line)
        elif re.fullmatch(r"(?:\w+(?:\[\])? )?Function .+? Global", line, re.I):
            if not comments:
                raise ValueError(f"Add a usage comment above {line}")
            lines.extend([*comments, line + " Native", ""])
            count += 1
            comments.clear()
        elif line.strip():
            comments.clear()
    if not count or count != len(re.findall(r"(?im)^EndFunction\b", source)):
        raise ValueError("Check the public API declarations.")
    return "\n".join(lines)


def files():
    yield "CompilerOnly/MMEExtensionsAPI.psc", declarations((ROOT / API).read_text(encoding="utf-8-sig")).encode()
    yield "requirements.txt", b"mcp==1.27.2\n"
    for name in ("tools/mme_mcm.py", "tools/check_mme_mcm_adapter.py", "tools/examples/MMEStatusExample.psc",
                 "docs/developer/SkyLink-MCM.md", "docs/developer/Milk-Maid-Followers.md", "docs/developer/MCM-Catalog.md",
                 "docs/developer/MMEExtensions-Modding-API.md", "docs/Milk-Fullness-API.md",
                 "docs/developer/Exhaustion-API.md", "docs/developer/Shout-Breastfeeding.md"):
        data = (ROOT / name).read_bytes()
        # The standalone Developer kit puts both API references in the same folder.
        if name == "docs/developer/MMEExtensions-Modding-API.md":
            data = data.replace(b"](../Milk-Fullness-API.md)", b"](Milk-Fullness-API.md)")
        yield Path(name).name, data


def verify(path):
    with zipfile.ZipFile(path) as archive:
        config = ElementTree.fromstring(archive.read("fomod/ModuleConfig.xml"))
        for node in config.findall(".//*[@source]"):
            source = node.get("source").replace("\\", "/").strip("/").casefold()
            if source in ("", ".") or Path(source).parts[0] == "developer":
                raise ValueError("Developer files must stay outside game installs.")
        expected = {"Developer/" + name: data for name, data in files()}
        actual = [n for n in archive.namelist() if n.startswith("Developer/") and not n.endswith("/")]
        if sorted(actual) != sorted(expected) or any(archive.read(n) != data for n, data in expected.items()):
            raise ValueError("Developer files are missing, stale or unexpected.")
        if archive.read(API.as_posix()).decode("utf-8-sig").splitlines() != (ROOT / API).read_text(encoding="utf-8-sig").splitlines():
            raise ValueError("Packaged public API source is stale.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--stage", type=Path)
    mode.add_argument("--verify", type=Path)
    args = parser.parse_args()
    if args.verify:
        verify(args.verify)
    else:
        for name, data in files():
            dest = args.stage / "Developer" / name
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
