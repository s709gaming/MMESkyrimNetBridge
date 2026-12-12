"""Package optional developer files separately from the game installer."""
from pathlib import Path
import re
import zipfile

ROOT = Path(__file__).resolve().parents[1]
API = ROOT / "Source/Scripts/MMEExtensionsAPI.psc"
STUB = "compiler-only/MMEExtensionsAPI.psc"


def declarations():
    source = API.read_text(encoding="utf-8-sig")
    headers = re.findall(r"(?im)^(?:\w+(?:\[\])? )?Function .+? Global[ \t]*$", source)
    if len(headers) != len(re.findall(r"(?im)^EndFunction\b", source)):
        raise ValueError("Review the public declarations before shipping the kit.")
    return ("Scriptname MMEExtensionsAPI Hidden\n\n"
            "; Compiler input only. Never install or compile this file into the game.\n"
            "; The player package supplies the working script.\n\n"
            + "\n".join(line.rstrip() + " Native" for line in headers) + "\n")


if __name__ == "__main__":
    dest = ROOT / "dist/MME Extensions - API and MCP Developer Kit.zip"
    dest.parent.mkdir(exist_ok=True)
    files = ("tools/mme_mcm.py", "tools/check_mme_mcm_adapter.py", "docs/SkyLink-MCM.md",
             "docs/MMEExtensions-Modding-API.md", "docs/Milk-Fullness-API.md",
             "docs/Exhaustion-API.md", "docs/Shout-Breastfeeding.md",
             "docs/maintenance/public-api-checks.md", "docs/maintenance/mcm-control-checks.md",
             "docs/maintenance/api-27-checks.md",
             "tools/examples/MMEStatusExample.psc")
    with zipfile.ZipFile(dest, "w", compression=zipfile.ZIP_DEFLATED) as z:
        z.writestr(STUB, declarations())
        z.writestr("requirements.txt", "mcp==1.27.2\n")
        for path in files:
            if path == "docs/Shout-Breastfeeding.md":
                # Preserve UTF-8 arrows while repairing legacy apostrophes in this copy.
                text = (ROOT / path).read_bytes().decode("utf-8", errors="surrogateescape")
                z.writestr(Path(path).name, text.replace(chr(0xDC92), "'"))
            else:
                z.write(ROOT / path, Path(path).name)
    with zipfile.ZipFile(dest) as z:
        assert z.testzip() is None
        assert z.read(STUB).decode() == declarations()
        assert not any(n.lower().endswith(".pex") for n in z.namelist())
    print(dest)
