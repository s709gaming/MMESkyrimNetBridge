"""A bytecode replacement after manifest creation must stop publication."""
import hashlib
import io
import json
import tempfile
import unittest
import zipfile
from pathlib import Path

from unittest.mock import patch
from verify_ostim_pairs import BASE, canonical_assembly, compare_pex, verify_ostim_pairs


class ArchivePairs(unittest.TestCase):
    def test_comparison_preserves_arguments_branches_and_instructions(self):
        code = (
            ".objectTable\n"
            "\t.function Example\n\t.param a Int\n\t.param b Int\n"
            "\t.code\n\tJumpF a _label17   ;@line 3\n\tReturn b\n"
            "\t_label17:\n\tReturn a\n\t.endCode\n\t.endFunction\n"
            "\t.function Empty\n\t.code\n\t.endCode\n\t.endFunction\n"
            ".endObjectTable\n"
        )
        original = canonical_assembly(code)
        renamed = code.replace("_label17", "_label2")
        self.assertEqual(canonical_assembly(renamed), original)
        for changed in (
            code.replace("Return a", "Return b"),
            code.replace("JumpF a", "JumpT a"),
            code.replace("_label17:", "_label18:"),
            code.replace("\tReturn b\n\t_label17:", "\t_label17:\n\tReturn b"),
            code.replace("a Int\n\t.param b", "b Int\n\t.param a"),
        ):
            self.assertNotEqual(canonical_assembly(changed), original)

    def test_changed_setting_in_real_bytecode_is_rejected(self):
        script = BASE + "Scripts/MMETrapChance.pex"
        data = (Path(__file__).resolve().parents[1] / script).read_bytes()
        key = b"trapMilkFullnessBonusPercent"
        self.assertIn(key, data)
        altered = data.replace(key, key[:-1] + b"X")
        with self.assertRaisesRegex(ValueError, "Instructions differ"):
            compare_pex(script, data, altered)

    def test_compiled_file_swapped_after_manifest(self):
        source = BASE + "Source/Scripts/Example.psc"
        compiled = BASE + "Scripts/Example.pex"
        files = {source: b"source", compiled: b"compiled", BASE + "MilkModNEW.esp": b"backend", "MMEAlert.esp": b"core"}
        row = dict(script="Example", sourceSHA256=hashlib.sha256(files[source]).hexdigest(),
                   compiledSHA256=hashlib.sha256(files[compiled]).hexdigest())
        with tempfile.TemporaryDirectory() as temporary:
            project = Path(temporary)
            for name, data in files.items():
                path = project / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(data)
            for changed in (False, True):
                with self.subTest(changed=changed), zipfile.ZipFile(io.BytesIO(), "w") as archive:
                    if changed:
                        files[compiled] = b"replaced"
                        (project / compiled).write_bytes(files[compiled])
                    for name, data in files.items():
                        archive.writestr(name, data)
                    archive.writestr(BASE + "BuildManifest.json", json.dumps({
                        "pairs": [row], "pluginSHA256": hashlib.sha256(b"backend").hexdigest(),
                        "dialoguePluginSHA256": hashlib.sha256(b"core").hexdigest(),
                    }))
                    if changed:
                        with self.assertRaisesRegex(ValueError, "manifest hash mismatch"):
                            verify_ostim_pairs(archive, project)
                        with self.assertRaisesRegex(ValueError, "manifest hash mismatch"):
                            verify_ostim_pairs(archive, project, published_differences=[])
                    else:
                        self.assertEqual(verify_ostim_pairs(archive, project), 1)
                        (project / compiled).write_bytes(b"rebuilt")
                        with self.assertRaisesRegex(ValueError, "differs from build input"):
                            verify_ostim_pairs(archive, project)
                        differences = []
                        with patch("verify_ostim_pairs.compare_pex") as compare:
                            self.assertEqual(verify_ostim_pairs(archive, project, published_differences=differences), 1)
                            compare.assert_called_once_with(compiled, b"rebuilt", b"compiled")
                        self.assertEqual(differences, [compiled])
                        (project / compiled).write_bytes(files[compiled])
                        (project / source).write_bytes(b"new source")
                        with self.assertRaisesRegex(ValueError, "differs from build input"):
                            verify_ostim_pairs(archive, project, published_differences=[])
                        (project / source).write_bytes(files[source])


if __name__ == "__main__":
    unittest.main()
