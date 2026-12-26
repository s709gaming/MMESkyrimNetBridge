"""Negative controls for the Pandora registration failure."""
from io import BytesIO
from pathlib import Path
from shutil import copytree
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile

from verify_arousal_archive import ANIMS, GRAPH, LIST, SOURCE, verify


class ArousalArchiveTests(unittest.TestCase):
    def setUp(self):
        self.payload = {key: (SOURCE / Path(key).name).read_bytes() for key in (GRAPH, LIST)}
        for clip in SOURCE.glob("* aroused/*.hkx"):
            self.payload[f"{ANIMS}/{clip.name}"] = clip.read_bytes()

    def archive(self):
        stream = BytesIO()
        with ZipFile(stream, "w") as package:
            for name, data in self.payload.items():
                package.writestr(name, data)
        return stream

    def test_complete_base_install(self):
        verify(self.archive())

    def test_beta_without_graph(self):
        del self.payload[GRAPH]
        with self.assertRaisesRegex(ValueError, "Behavior.hkx"):
            verify(self.archive())

    def test_optional_or_misplaced_graph(self):
        self.payload["fomod/choices/example/" + GRAPH] = self.payload.pop(GRAPH)
        with self.assertRaisesRegex(ValueError, "Behavior.hkx"):
            verify(self.archive())

    def test_wrong_behavior(self):
        self.payload[GRAPH] = (SOURCE / "FNIS_MMETraps_Behavior.hkx").read_bytes()
        with self.assertRaisesRegex(ValueError, "stale"):
            verify(self.archive())

    def test_stale_source_graph(self):
        # A stale graph can be copied correctly. Verify the actual event names too.
        self.payload[GRAPH] = self.payload[GRAPH].replace(
            b"MMEExt_Arousal_F_L1\0", b"MMEExt_Arousal_F_L0\0")
        with TemporaryDirectory() as tmp, patch("verify_arousal_archive.SOURCE", Path(tmp)):
            copytree(SOURCE, tmp, dirs_exist_ok=True)
            (Path(tmp) / Path(GRAPH).name).write_bytes(self.payload[GRAPH])
            with self.assertRaisesRegex(ValueError, "lacks MMEExt_Arousal_F_L1"):
                verify(self.archive())

    def test_missing_clip_or_list(self):
        for key in list(self.payload):
            if key.startswith(ANIMS + "/"):
                with self.subTest(file=key):
                    data = self.payload.pop(key)
                    with self.assertRaisesRegex(ValueError, "found 0"):
                        verify(self.archive())
                    self.payload[key] = data


if __name__ == "__main__":
    unittest.main()
