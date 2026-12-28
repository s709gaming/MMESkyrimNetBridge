"""Run local checks without building, installing or starting Skyrim."""
import argparse
import hashlib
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
ARCHIVE_TESTS = {"test_tentacle_package.py", "test_sse_compat.py"}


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
        if script.name in ARCHIVE_TESTS or script.name in wrapped:
            continue
        # Trap behavior runs even without a ZIP. Its installer check needs the chosen ZIP.
        args = [archive, "--compare-published"] if archive and script.name == "test_external_traps.py" else []
        yield script.stem, python + [script, *args]
    yield "verify_reaction_voice", python + [TOOLS / "verify_reaction_voice.py"]
    for script in wrappers:
        yield script.stem, [shell, "-NoProfile", "-NonInteractive", "-File", script]
    if mcp_python:
        yield "check_mme_mcm_adapter", [mcp_python, "-B", TOOLS / "check_mme_mcm_adapter.py"]
    if archive:
        yield "developer_files", python + [TOOLS / "stage_developer_files.py", "--verify", archive]
        for check in ("test_sse_compat", "verify_vendor_rescue_archive", "verify_movement_catalog_archive",
                      "verify_trap_chance_archive", "check_mme_startup", "verify_fomod_sources",
                      "verify_patron_encounter_archive", "verify_arousal_archive"):
            options = ["--compare-published"] if check in (
                "verify_trap_chance_archive", "verify_patron_encounter_archive") else []
            yield check, python + [TOOLS / (check + ".py"), archive, *options]
        yield "test_tentacle_package", python + [TOOLS / "test_tentacle_package.py", archive, "--compare-published",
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
    lines = log.read_text(encoding="utf-8", errors="replace")
    if code in (0, 5) and re.search(r"(?m)^Ran 0 tests? in ", lines):
        status = "empty"
    skipped = sum(map(int, re.findall(r"(?m)^OK \(.*?skipped=(\d+)", lines)))
    reason = ""
    if status in ("failed", "error"):
        evidence = [line.strip() for line in lines.splitlines() if line.strip()]
        reason = next((line for line in reversed(evidence) if "Error:" in line),
                      evidence[-1] if evidence else f"Exit code {code}")[:240]
    elif status == "timeout":
        reason = f"Exceeded {timeout} seconds"
    elif status == "empty":
        reason = "No tests ran"
    return dict(name=name, status=status, exitCode=code, log=log.name, skipped=skipped, reason=reason,
                seconds=round(time.monotonic() - start, 3), command=list(map(str, command)))


def archive_hash(path):
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def collect(jobs, out, timeout, omitted, archive=None):
    results = []
    report = dict(complete=False, omitted=omitted, suites=results)
    if archive:
        report.update(archive=str(archive), sha256=archive_hash(archive))
    summary = out / "summary.json"

    def save():
        pending = summary.with_suffix(".tmp")
        pending.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        # On Windows a reader can briefly deny replacement of the open report.
        for delay in (0.02, 0.05, 0.1, 0.2, 0):
            try:
                pending.replace(summary)
                break
            except PermissionError as error:
                if not delay or getattr(error, "winerror", None) not in (5, 32):
                    raise
                time.sleep(delay)

    save()
    for name, command in jobs:
        item = run(name, command, out, timeout)
        # Only the ZIP-specific trap check may be skipped in a source-only run.
        allowed = 1 if name == "test_external_traps" and "player ZIP" in omitted else 0
        if item["skipped"] > allowed and item["status"] == "passed":
            item.update(status="incomplete", reason=f'{item["skipped"]} unexpected skips')
        results.append(item)
        save()
        if item["status"] != "passed":
            print(item["status"].upper(), item["log"], item["reason"], flush=True)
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
    if archive and (not archive.is_file() or archive_hash(archive) != report["sha256"]):
        report["archiveChanged"] = True
        print("ZIP changed during testing. Run again on a stable copy.")
    report.update(complete=True, ok=not failed and not report.get("archiveChanged"),
                  passed=len(results) - failed, failed=failed,
                  skipped=sum(item["skipped"] for item in results))
    save()
    verdict = "PASS" if report["ok"] else "FAIL"
    print(f'{verdict} | {len(results) - failed} suites passed, {failed} failed, '
          f'{report["skipped"]} skipped tests. Omitted: {", ".join(omitted)}')
    return int(not report["ok"])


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
    if archive and not archive.is_file():
        parser.error(f"ZIP not found: {archive}. Use --archive PATH or --skip-archive.")
    omitted = ["live Skyrim"]
    if not archive:
        omitted.append("player ZIP")
    if not args.mcp_python:
        omitted.append("MCP adapter")
    folder = ROOT / "build/diagnostics"
    folder.mkdir(parents=True, exist_ok=True)
    out = Path(tempfile.mkdtemp(prefix="regression-", dir=folder))
    print(out / "summary.json", flush=True)
    return collect(suites(out, archive, args.mcp_python, args.shell), out, args.timeout, omitted, archive)


if __name__ == "__main__":
    sys.exit(main())
