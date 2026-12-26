"""Check the installer layer's staging boundaries without a game or source assets."""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import release


class MilkMagicBuild(unittest.TestCase):
    def setUp(self):
        space = TemporaryDirectory()
        self.addCleanup(space.cleanup)
        self.root = Path(space.name).resolve()
        scope = patch.object(release, 'ROOT', self.root)
        scope.start()
        self.addCleanup(scope.stop)
        self.output = self.root/'build/Magic'
        self.stage = self.root/'build/layer'
        self.backup = self.root/'build/previous'
        self.stage.mkdir(parents=True)
        (self.stage/'MMESprayTest.esp').write_bytes(b'new')

    def test_outside_folder_and_unrelated_files_stay_untouched(self):
        for path in (self.root/'mods', self.root/'build', self.root/'build/../mods'):
            with self.assertRaises(ValueError):
                release.destination(path)
        self.output.mkdir()
        extra = self.output/'meta.ini'
        extra.write_bytes(b'not owned')
        with self.assertRaises(ValueError):
            release.destination(self.output)
        (self.output/'MMESprayTest.esp').write_bytes(b'old')
        with self.assertRaises(ValueError):
            release.publish(self.stage, self.output, self.backup)
        self.assertEqual(extra.read_bytes(), b'not owned')

    def test_first_build_and_rebuild(self):
        self.assertEqual(release.destination(self.output), self.output)
        release.publish(self.stage, self.output, self.backup)
        self.assertFalse(self.backup.exists())
        self.stage.mkdir()
        (self.stage/'MMESprayTest.esp').write_bytes(b'second')
        release.publish(self.stage, release.destination(self.output), self.backup)
        self.assertEqual((self.output/'MMESprayTest.esp').read_bytes(), b'second')
        self.assertEqual((self.backup/'MMESprayTest.esp').read_bytes(), b'new')

    def test_failed_promotion_restores_previous_layer(self):
        self.output.mkdir()
        (self.output/'MMESprayTest.esp').write_bytes(b'old')
        rename = Path.rename

        def interrupted(src, target):
            if src == self.stage:
                raise OSError('test promotion interrupted')
            return rename(src, target)

        with patch.object(Path, 'rename', interrupted), self.assertRaises(OSError):
            release.publish(self.stage, self.output, self.backup)
        self.assertFalse(self.backup.exists())
        self.assertEqual((self.output/'MMESprayTest.esp').read_bytes(), b'old')

    def test_lab_commands_are_development_only(self):
        names = release.COMMON + release.PATCHES + release.MAGIC
        self.assertEqual(len(names), len(set(names)))
        self.assertFalse(set(names) & {'MMESprayTests', 'MMESprayLab'})
        self.assertIn('MMESprayAssist', names)
        self.assertIn('MMEMaidRosterUI', names)


if __name__ == '__main__':
    unittest.main()
