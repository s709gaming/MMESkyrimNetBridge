"""A bytecode replacement after manifest creation must stop publication."""
import hashlib
import io
import json
import tempfile
import unittest
import zipfile
from pathlib import Path

from verify_ostim_pairs import BASE, verify_ostim_pairs


class ArchivePairs(unittest.TestCase):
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
                    else:
                        self.assertEqual(verify_ostim_pairs(archive, project), 1)


if __name__ == "__main__":
    unittest.main()
