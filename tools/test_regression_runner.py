"""Make new suites visible and prove the runner reports real failures."""
from contextlib import asynccontextmanager, redirect_stdout
import io
import json
import os
from pathlib import Path
import re
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile

from check_mme_live import check_both
from run_regression import ARCHIVE, ROOT, TOOLS, calls, collect, suites
from verify_fomod_sources import verify_core_scripts


class Coverage(unittest.TestCase):
    def test_package_reaches_every_suite(self):
        package = set(calls(ROOT / "build-package.ps1"))
        wrappers = list(TOOLS.glob("Test-*.ps1"))
        for script in wrappers:
            self.assertIn(script.name, package)
        covered = package.union(*(calls(script) for script in wrappers))
        # Native wrappers use both inline compiler commands and variable paths.
        for script in wrappers:
            for line in script.read_text(encoding="utf-8-sig").splitlines():
                if not line.lstrip().startswith("#"):
                    covered.update(re.findall(r'test_\w+\.cpp', line))
        expected = {p.name for p in TOOLS.glob("test_*.*") if p.suffix in (".cpp", ".py", ".cjs")}
        self.assertGreater(len(expected), 0)
        self.assertEqual(sorted(expected - covered), [], "Connect new tests to build-package.ps1")

    def test_summary_retries_a_windows_reader_lock_only_briefly(self):
        busy = PermissionError("report is open")
        busy.winerror = 5
        with tempfile.TemporaryDirectory() as directory, patch("run_regression.time.sleep") as sleep:
            out = Path(directory)
            replace = Path.replace
            attempts = []
            def transient(source, destination):
                attempts.append(destination)
                if len(attempts) == 1:
                    raise busy
                return replace(source, destination)
            with patch.object(Path, "replace", transient), redirect_stdout(io.StringIO()):
                collect([("ok", [sys.executable, "-c", "print(1)"])], out, 10, [])
            self.assertTrue(json.loads((out / "summary.json").read_text())["complete"])
            sleep.assert_called_once_with(0.02)
            with patch.object(Path, "replace", side_effect=busy) as locked:
                with self.assertRaises(PermissionError):
                    collect([("ok", [sys.executable, "-c", "print(1)"])], out, 10, [])
                self.assertEqual(locked.call_count, 5)

    def test_master_has_no_missing_or_duplicate_logs(self):
        names = [name for name, _ in suites(ROOT, ARCHIVE, sys.executable, "powershell.exe")]
        self.assertEqual(len(names), len(set(names)))
        nested = {Path(name).stem for p in TOOLS.glob("Test-*.ps1") for name in calls(p)}
        expected = {p.stem for pattern in ("Test-*.ps1", "test_*.py") for p in TOOLS.glob(pattern)}
        self.assertEqual(expected - set(names) - nested, set())
        self.assertIn("check_mme_mcm_adapter", names)
        self.assertIn("verify_dungeon_package", names)

    def test_zip_checks_use_the_selected_candidate_or_stay_off(self):
        candidate = ROOT / "other builds" / "candidate.zip"
        full = dict(suites(ROOT, candidate, None, "pwsh"))
        source = dict(suites(ROOT, None, None, "pwsh"))
        self.assertNotIn("check_mme_mcm_adapter", full)
        for name in ("test_external_traps", "test_sse_compat", "test_tentacle_package", "verify_fomod_sources",
                     "verify_dungeon_package", "developer_files", "installer_xml"):
            self.assertIn(candidate, full[name], name)
            self.assertNotIn(ARCHIVE, full[name], name)
            if name != "test_external_traps":
                self.assertNotIn(name, source)
        self.assertEqual(full["test_external_traps"], source["test_external_traps"] + [candidate, "--compare-published"])

    def test_core_scripts_must_be_present_and_current_in_the_selected_zip(self):
        files = {
            "Source/Scripts/MMEWorkHandoff.psc": b"work",
            "Scripts/MMEWorkHandoff.pex": b"compiled work",
            "Source/Scripts/MilkQUEST.psc": b"override",
            "Scripts/MilkQUEST.pex": b"compiled override",
        }
        with tempfile.TemporaryDirectory() as folder:
            project = Path(folder)
            for name, data in files.items():
                local = project / name.replace("Scripts/MilkQUEST.psc", "MMECompatibilityOverrides/MilkQUEST.psc")
                local.parent.mkdir(parents=True, exist_ok=True)
                local.write_bytes(data)

            def check(contents):
                with zipfile.ZipFile(io.BytesIO(), "w") as archive:
                    for name, data in contents.items():
                        archive.writestr(name, data)
                    return verify_core_scripts(archive, project)

            self.assertEqual(check(files), 2)
            for name in files:
                with self.subTest(name=name):
                    missing = files.copy()
                    del missing[name]
                    with self.assertRaisesRegex(ValueError, "missing " + re.escape(name)):
                        check(missing)
                    with self.assertRaisesRegex(ValueError, "stale or empty " + re.escape(name)):
                        check({**files, name: b"old"})

    def test_unexpected_skips_and_replaced_zip_are_reported(self):
        with tempfile.TemporaryDirectory() as folder, redirect_stdout(io.StringIO()):
            out = Path(folder)
            archive = out / "candidate.zip"
            archive.write_bytes(b"first")
            skip = [sys.executable, "-c", "print('OK (skipped=1)')"]
            jobs = [("test_external_traps", skip)]
            self.assertEqual(collect(jobs, out, 5, ["player ZIP"]), 0)
            self.assertEqual(collect(jobs, out, 5, [], archive), 1)
            report = json.loads((out / "summary.json").read_bytes())
            self.assertEqual(report["suites"][0]["status"], "incomplete")
            self.assertEqual(report["skipped"], 1)
            swap = [sys.executable, "-c", "import sys; open(sys.argv[1], 'wb').write(b'new')", archive]
            self.assertEqual(collect([("swap", swap)], out, 5, [], archive), 1)
            report = json.loads((out / "summary.json").read_bytes())
            self.assertTrue(report["archiveChanged"])
            self.assertFalse(report["ok"])

    def test_comments_and_unchecked_exit_codes_do_not_count(self):
        with tempfile.TemporaryDirectory() as folder:
            script = Path(folder) / "example.ps1"
            command = "& python -B (Join-Path $root 'tools/test_example.py')\n"
            script.write_text("# " + command)
            self.assertEqual(list(calls(script)), [])
            script.write_text(command + "Write-Host 'done'\n")
            with self.assertRaisesRegex(ValueError, "ignores failures"):
                list(calls(script))

    def test_collect_continues_after_failure_timeout_and_missing_tool(self):
        python = [sys.executable, "-c"]
        jobs = [
            ("failed", python + ["import sys; print('failure evidence', file=sys.stderr); sys.exit(7)"]),
            ("hang", python + ["import time; time.sleep(20)"]),
            ("missing", ["MME-no-such-test-command.exe"]),
            ("assertions", python + ["assert False"]),
            ("empty", python + ["import unittest; unittest.main()"]),
            ("empty_old", python + ["print('Ran 0 tests in 0.001s')"]),
            ("last", python + ["print('finished')"]),
        ]
        with tempfile.TemporaryDirectory(prefix="MME tests ") as folder, redirect_stdout(io.StringIO()):
            out = Path(folder)
            with patch.dict(os.environ, PYTHONOPTIMIZE="1"):
                self.assertEqual(collect(jobs, out, 2, ["live Skyrim"]), 1)
            report = json.loads((out / "summary.json").read_bytes())
            self.assertTrue(report["complete"])
            self.assertEqual((report["passed"], report["failed"]), (1, 6))
            self.assertEqual([item["status"] for item in report["suites"]],
                             ["failed", "timeout", "error", "failed", "empty", "empty", "passed"])
            self.assertEqual(report["suites"][0]["exitCode"], 7)
            self.assertIn("failure evidence", (out / "failed.log").read_text())
            self.assertIn("finished", (out / "last.log").read_text())


class LiveProbe(unittest.IsolatedAsyncioTestCase):
    def setUp(self):
        self.calls = []
        self.setting = {True: "0.06", False: "0.06"}
        self.total = 138
        self.native = 29
        self.logging = False
        self.last = None
        self.stale = False
        self.events = 0
        self.noisy = False

    @asynccontextmanager
    async def connect(self, server):
        async def request(key, operation, text):
            self.calls.append((bool(server), key, operation, text))
            if operation == "tool_catalog":
                return json.dumps(dict(api=37, tools=[{"name": str(i)} for i in range(34)]))
            self.assertEqual(operation, "run_tool")
            if key == "mme_mcm":
                self.assertEqual(json.loads(text), {"action":"get", "key":"original.MilkGenValue"})
                return json.dumps(dict(key="original.MilkGenValue", current=self.setting[bool(server)]))
            if key == "mme_event_stats":
                return json.dumps(dict(session=4, loggingNow=self.logging, source="MMEExtensions.log",
                                       writeFailed=False, performance={}, lastRegression=self.last,
                                       mmeLines=self.events, nativeLines=self.events, papyrusLines=0))
            if key == "mme_regression":
                self.assertEqual(json.loads(text), {"confirm": True})
                if not self.stale:
                    self.last = dict(run=1 + (self.last or {}).get("run", 0), passed=self.total, failed=0,
                                     nativePassed=self.native, nativeFailed=0, elapsedMs=500, failures=[])
                self.events += int(self.noisy)
                return json.dumps(dict(stage="passed", passed=self.total, failed=0, total=self.total))
            self.assertIn(key, ("mme_armor_status", "mme_troubleshoot"))
            return json.dumps(dict(id="00000014", loaded=True))
        yield request

    async def test_read_only_by_default_and_disagrees_on_stale_reply(self):
        with redirect_stdout(io.StringIO()):
            await check_both(self.connect, "SkyLink", False)
            self.assertEqual(len(self.calls), 10)
            self.assertFalse(any(key == "mme_regression" for _, key, _, _ in self.calls))
            self.setting[False] = "0.09"
            with self.assertRaisesRegex(ValueError, "disagree on setting"):
                await check_both(self.connect, "SkyLink", False)

    async def test_only_enabled_diagnostics_can_grow_across_a_run(self):
        with redirect_stdout(io.StringIO()):
            self.noisy = True
            with self.assertRaisesRegex(ValueError, "logging off"):
                await check_both(self.connect, "SkyLink", True)
            self.logging = True
            await check_both(self.connect, "SkyLink", True)

    async def test_rejects_stale_or_missing_native_results(self):
        with redirect_stdout(io.StringIO()):
            await check_both(self.connect, "SkyLink", True)
            self.stale = True
            with self.assertRaisesRegex(ValueError, "stale or incomplete"):
                await check_both(self.connect, "SkyLink", True)
            self.stale = False
            self.native = 0
            with self.assertRaisesRegex(ValueError, "stale or incomplete"):
                await check_both(self.connect, "SkyLink", True)

    async def test_explicit_regression_checks_both_routes_and_rejects_empty_results(self):
        with redirect_stdout(io.StringIO()):
            await check_both(self.connect, "SkyLink", True)
            self.assertEqual([s for s, k, _, _ in self.calls if k == "mme_regression"], [True, False])
            self.total = 0
            with self.assertRaisesRegex(ValueError, "missing or failed"):
                await check_both(self.connect, "SkyLink", True)


if __name__ == "__main__":
    unittest.main()
