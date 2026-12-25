"""Decode the combat overrides without requiring a running game."""

from struct import unpack, unpack_from
from unittest import TestCase, main

from mage_package import packages


def fields(body, tag):
    offset = 0
    while offset < len(body):
        name, size = unpack_from('<4sH', body, offset)
        offset += 6
        if name == tag:
            yield body[offset:offset + size]
        offset += size
    if offset != len(body):
        raise ValueError('Truncated package field')


class MagePackages(TestCase):
    def test_combat_only_and_template_order(self):
        self.assertEqual([fid for fid, _ in packages()], [0x01000830, 0x01000831, 0x01000832])
        for fid, body in packages():
            self.assertEqual(next(fields(body, b'PKDT'))[4:6], bytes([18, 4]))
            count, template, version = unpack('<III', next(fields(body, b'PKCU')))
            self.assertEqual(count, len(list(fields(body, b'ANAM'))))
            indices = [value[0] for value in fields(body, b'UNAM')]
            if fid == 0x01000832:
                self.assertEqual((template, version), (0x16FAA, 3))
                self.assertEqual(indices, [0, 2, 4])
            else:
                self.assertEqual((template, version), (0x504F5, 1))
                self.assertEqual(indices, list(range(2, 13)))
            self.assertEqual(next(fields(body, b'XNAM'))[0], max(indices) + 1)

    def test_directed_casts(self):
        expected = ((0x01000821, 0x01000834, 9.4), (0x0100082A, 0x01000835, 0))
        for (_, body), (spell, order, hold) in zip(packages()[:2], expected):
            selectors = [unpack('<III', value) for value in fields(body, b'PTDA')]
            self.assertEqual(selectors, [(1, spell, 0), (3, 0x01000833, 0)])
            conditions = [unpack('<B3xf6I', value) for value in fields(body, b'CTDA')]
            self.assertEqual(conditions, [(0, 1, 362, order, 0, 0, 0, 0xFFFFFFFF)])
            values = list(fields(body, b'CNAM'))
            self.assertEqual(values[0], b'\x01')
            for value in values[1:3]:
                self.assertAlmostEqual(unpack('<f', value)[0], hold, places=5)
            self.assertEqual([unpack('<i', value)[0] for value in values[5:7]], [256, 256])
            self.assertEqual(values[7], b'\x00')

    def test_only_spray_has_short_recasts(self):
        for (_, body), gap in zip(packages()[:2], ((0.35, 0.65), (2.1, 2.6))):
            values = list(fields(body, b'CNAM'))
            for value, expected in zip(values[3:5], gap):
                self.assertAlmostEqual(unpack('<f', value)[0], expected, places=5)

    def test_reposition_uses_the_same_enemy(self):
        _, move = packages()[-1]
        self.assertEqual(unpack('<III', next(fields(move, b'PLDT'))), (6, 0x01000833, 100))
        self.assertEqual(list(fields(move, b'CNAM')), [b'\x00', b'\x00'])


if __name__ == '__main__':
    main()
