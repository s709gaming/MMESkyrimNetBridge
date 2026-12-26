"""Check spell mixing with synthetic PCM so the tests need no private assets."""

from pathlib import Path
from struct import pack, unpack
from tempfile import TemporaryDirectory
from unittest import TestCase, main

from spell_audio import copy_spell_sound


def chunk(tag, data):
    return pack('<4sI', tag, len(data)) + data + bytes(len(data) % 2)


def sound(level, *, channels=1, end=2499, spike=0):
    fmt = pack('<HHIIHH', 1, channels, 1000, 2000, 2, 16)
    smpl = pack('<15I', *([0] * 7), 1, 0, 0, 0, 1800, end, 0, 0)
    samples = [3900] * 700 + [level] * 1850 + [3200] * 450
    if spike:
        samples[1250] = spike
    pcm = pack('<3000h', *(x if i % 2 else -x for i, x in enumerate(samples)))
    body = (b'WAVE' + chunk(b'JUNK', b'data smpl') + chunk(b'fmt ', fmt)
            + chunk(b'data', pcm) + chunk(b'smpl', smpl) + chunk(b'inst', bytes(7)))
    return chunk(b'RIFF', body)


class SpellAudio(TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.source = Path(temp.name, 'source.wav')
        self.dest = Path(temp.name, 'copy.wav')

    def process(self, wav):
        self.source.write_bytes(wav)
        copy_spell_sound(self.source, self.dest)
        self.assertEqual(self.source.read_bytes(), wav)
        result = self.dest.read_bytes()
        start = wav.index(b'data' + pack('<I', 6000)) + 8
        self.assertEqual(result[:start], wav[:start])
        self.assertEqual(result[start + 6000:], wav[start + 6000:])
        return unpack('<3000h', result[start:start + 6000])

    def test_quiet_and_loud_loops_get_one_steady_level_and_smooth_fades(self):
        for level in (220, 3700):
            with self.subTest(level=level):
                mixed = self.process(sound(level))
                target = round(32768 * 10**(-28/20))
                self.assertEqual(mixed[1800:2500], (-target, target) * 350)
                self.assertAlmostEqual(mixed[1] / 3900, mixed[-1] / 3200, places=3)
                envelope = list(map(abs, mixed[700:2550]))
                self.assertLess(max(abs(a - b) for a, b in zip(envelope, envelope[1:])), 100)

    def test_peak_trim_covers_transients_during_the_fade(self):
        mixed = self.process(sound(220, spike=32767))
        self.assertEqual(max(map(abs, mixed)), round(32768 * 10**(-2/20)))

    def test_reject_bad_input_before_writing(self):
        for wav in (sound(0), sound(220, channels=2), sound(220, end=3000), sound(220)[:-1]):
            self.source.write_bytes(wav)
            with self.assertRaises(ValueError):
                copy_spell_sound(self.source, self.dest)
            self.assertFalse(self.dest.exists())

    def test_never_overwrite_source(self):
        wav = sound(220)
        self.source.write_bytes(wav)
        with self.assertRaises(ValueError):
            copy_spell_sound(self.source, self.source)
        self.assertEqual(self.source.read_bytes(), wav)


if __name__ == '__main__':
    main()
