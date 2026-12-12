"""Make new suites visible and prove the runner reports real failures."""
from contextlib import redirect_stdout
import io
import json
import os
from pathlib import Path
import re
import sys
import tempfile
import unittest
from unittest.mock import patch

from run_regression import ARCHIVE, ROOT, TOOLS, calls, collect, suites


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

    def test_master_has_no_missing_or_duplicate_logs(self):
        names = [name for name, _ in suites(ROOT, ARCHIVE, sys.executable, "powershell.exe")]
        self.assertEqual(len(names), len(set(names)))
        nested = {Path(name).stem for p in TOOLS.glob("Test-*.ps1") for name in calls(p)}
        expected = {p.stem for pattern in ("Test-*.ps1", "test_*.py") for p in TOOLS.glob(pattern)}
        self.assertEqual(expected - set(names) - nested, set())
        self.assertIn("check_mme_mcm_adapter", names)
        self.assertIn("verify_dungeon_package", names)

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


if __name__ == "__main__":
    unittest.main()
