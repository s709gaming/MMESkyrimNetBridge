"""Run local checks without building, installing or starting Skyrim."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
DLL = ROOT / "build/native-release/package/SKSE/Plugins/MMEExtensions.dll"
ARCHIVE = ROOT / "dist/MME Extensions.zip"
ARCHIVE_TEST = "test_tentacle_package.py"


def calls(script):
    """Direct test commands only. A comment or an error message doesn't run a test."""
    lines = script.read_text(encoding="utf-8-sig").splitlines() + [""]
    for index, line in enumerate(lines):
        match = re.match(r'^\s*&\s+(?:(?:python|\$python|node)\s+(?:-B\s+)?)?'
                         r'\(Join-Path\s+\$\w+\s+["\x27](?:tools[/\\])?'
                         r'(test_\w+\.(?:py|cjs)|Test-[\w-]+\.ps1)["\x27]\)', line)
        if match:
            name = match[1]
            if not name.endswith(".ps1") and not re.match(
                    r"^\s*if\s*\(\$LASTEXITCODE", lines[index + 1], re.I):
                raise ValueError(f"{script.name} ignores failures from {name}")
            yield name


def suites(out, archive, mcp_python, shell):
    python = [sys.executable, "-B"]
    wrappers = sorted(TOOLS.glob("Test-*.ps1"))
    wrapped = {name for script in wrappers for name in calls(script)}
    for script in sorted(TOOLS.glob("test_*.py")):
        if script.name != ARCHIVE_TEST and script.name not in wrapped:
            yield script.stem, python + [script]
    yield "verify_reaction_voice", python + [TOOLS / "verify_reaction_voice.py"]
    for script in wrappers:
        yield script.stem, [shell, "-NoProfile", "-NonInteractive", "-File", script]
    if mcp_python:
        yield "check_mme_mcm_adapter", [mcp_python, "-B", TOOLS / "check_mme_mcm_adapter.py"]
    if archive:
        for check in ("verify_vendor_rescue_archive", "verify_movement_catalog_archive",
                      "verify_trap_chance_archive", "check_mme_startup", "verify_fomod_sources",
                      "verify_patron_encounter_archive"):
            options = ["--compare-published"] if check in (
                "verify_trap_chance_archive", "verify_patron_encounter_archive") else []
            yield check, python + [TOOLS / (check + ".py"), archive, *options]
        yield "test_tentacle_package", python + [TOOLS / ARCHIVE_TEST, archive, "--compare-published",
                                                "--report", out / "tentacle.json"]
        yield "verify_dungeon_package", python + [
            TOOLS / "verify_dungeon_package.py", archive, "--native-dll", DLL,
            "--report", out / "dungeon.json", "--compare-published"]
        yield "installer_xml", [shell, "-NoProfile", "-NonInteractive", "-File",
                                TOOLS / "Test-FomodXmlEncoding.ps1", "-ArchivePath", archive]


def run(name, command, out, timeout):
    start = time.monotonic()
    log = out / (name + ".log")
    env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1", PYTHONUTF8="1")
    env.pop("PYTHONOPTIMIZE", None)  # Several contract scripts use plain assertions.
    env["PATH"] = str(Path(sys.executable).parent) + os.pathsep + env.get("PATH", "")
    status = "error"
    code = None
    with log.open("wb") as stream:
        try:
            with subprocess.Popen(command, cwd=ROOT, env=env, stdout=stream,
                                  stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL) as process:
                try:
                    code = process.wait(timeout=timeout)
                    status = "passed" if code == 0 else "failed"
                except subprocess.TimeoutExpired:
                    if os.name == "nt":
                        subprocess.run(["taskkill", "/T", "/F", "/PID", str(process.pid)],
                                       stdout=stream, stderr=subprocess.STDOUT)
                    process.kill()
                    status = "timeout"
        except OSError as error:
            stream.write(str(error).encode("utf-8"))
    # unittest returns 5 for an empty suite on newer Python and 0 on older versions.
    if code in (0, 5) and re.search(rb"(?m)^Ran 0 tests? in ", log.read_bytes()):
        status = "empty"
    return dict(name=name, status=status, exitCode=code, log=log.name,
                seconds=round(time.monotonic() - start, 3), command=list(map(str, command)))


def collect(jobs, out, timeout, omitted):
    results = []
    report = dict(complete=False, omitted=omitted, suites=results)
    summary = out / "summary.json"

    def save():
        pending = summary.with_suffix(".tmp")
        pending.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        pending.replace(summary)

    save()
    for name, command in jobs:
        item = run(name, command, out, timeout)
        results.append(item)
        save()
        if item["status"] != "passed":
            print(item["status"].upper(), item["log"], flush=True)
    if not results:
        raise ValueError("No regression checks were found")
    if (out / "tentacle.json").exists():
        diff = json.loads((out / "tentacle.json").read_bytes())["localRosterPexDifferences"]
        report["localRosterPexDifferences"] = diff
        if diff:
            print(f"Verified matching instructions in {len(diff)} rebuilt roster files.")
    if (out / "dungeon.json").exists():
        diff = json.loads((out / "dungeon.json").read_bytes())["localOStimPexDifferences"]
        report["localOStimPexDifferences"] = diff
        if diff:
            print(f"Verified matching instructions in {len(diff)} rebuilt OStim files.")
    failed = sum(item["status"] != "passed" for item in results)
    report.update(complete=True, passed=len(results) - failed, failed=failed)
    save()
    print(f'{len(results) - failed} suites passed, {failed} failed. Omitted: {", ".join(omitted)}')
    return int(failed != 0)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--mcp-python", default=os.getenv("MME_MCP_PYTHON"),
                        help="Python with the optional MCP SDK installed")
    parser.add_argument("--shell", default=shutil.which("pwsh") or "powershell.exe")
    parser.add_argument("--timeout", type=int, default=180, help="Seconds per suite")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--archive", type=Path, default=ARCHIVE, help="Published player ZIP to check")
    group.add_argument("--skip-archive", action="store_true")
    args = parser.parse_args()
    if args.timeout < 1:
        parser.error("Use a positive timeout")
    archive = None if args.skip_archive else args.archive.resolve()
    omitted = ["live Skyrim"]
    if not archive:
        omitted.append("player ZIP")
    if not args.mcp_python:
        omitted.append("MCP adapter")
    folder = ROOT / "build/diagnostics"
    folder.mkdir(parents=True, exist_ok=True)
    out = Path(tempfile.mkdtemp(prefix="regression-", dir=folder))
    print(out / "summary.json", flush=True)
    return collect(suites(out, archive, args.mcp_python, args.shell), out, args.timeout, omitted)


if __name__ == "__main__":
    sys.exit(main())
