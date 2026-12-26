"""Balance the private spell effects while keeping their original WAV loop points."""

from array import array
from math import sqrt
from struct import unpack_from
from sys import byteorder


def _chunks(wav):
    if wav[:4] != b'RIFF' or wav[8:12] != b'WAVE' or unpack_from('<I', wav, 4)[0] + 8 != len(wav):
        raise ValueError('Expected a complete RIFF WAVE file')
    pos = 12
    chunks = {}
    while pos < len(wav):
        if pos + 8 > len(wav):
            raise ValueError('Incomplete WAV chunk header')
        tag, length = unpack_from('<4sI', wav, pos)
        pos += 8
        if tag in (b'fmt ', b'data', b'smpl'):
            if tag in chunks:
                raise ValueError(f'Duplicate WAV chunk {tag!r}')
            chunks[tag] = memoryview(wav)[pos:pos + length]
        pos += length + (length & 1)
    if pos != len(wav) or len(chunks) != 3:
        raise ValueError('Expected PCM data and a sampler loop in a complete WAV')
    return chunks[b'fmt '], chunks[b'data'], chunks[b'smpl']


def _rms(samples):
    return sqrt(sum(x * x for x in samples) / len(samples))


def _fade(samples, start, end):
    # Ease into both constant levels without changing the waveform's timing.
    for i, value in enumerate(samples, 1):
        t = i / (len(samples) + 1)
        yield value * (start + (end - start) * t * t * (3 - 2 * t))


def _balance(samples, rate, start, stop):
    # Blast uses the opening second. Keep its natural attack and limit the
    # change to about 6 dB. Some clips also have a loud hit after the loop.
    attack = _rms(samples[:rate])
    loop = _rms(samples[start:stop])
    if not attack or not loop:
        raise ValueError('Silent spell opening or loop')
    outer = min(2.0, max(0.5, 32768 * 10**(-20/20) / attack))
    steady = min(10.0, 32768 * 10**(-28/20) / loop)

    # Give the largest boosts a longer fade so they don't accent a second
    # splash. Keep the whole loop at one gain and ease back before release.
    left = rate * 7 // 10
    fade_seconds = max(0.6, abs(steady - outer) / 5)
    right = min(start, left + round(rate * fade_seconds))
    tail = min(len(samples), stop + rate // 25)
    parts = [
        (samples[:left], outer),
        (list(_fade(samples[left:right], outer, steady)), 1),
        (samples[right:stop], steady),
        (list(_fade(samples[stop:tail], steady, outer)), 1),
        (samples[tail:], outer),
    ]
    # A single safety trim preserves dynamics and leaves 2 dB peak headroom.
    peak = max(max(map(abs, values), default=0) * gain for values, gain in parts)
    trim = min(1.0, 32768 * 10**(-2/20) / peak)
    return array('h', (round(x * gain * trim) for values, gain in parts for x in values))


def copy_spell_sound(source, destination):
    if destination.exists() and source.samefile(destination):
        raise ValueError('The private spell copy must be separate from its source')
    wav = bytearray(source.read_bytes())
    fmt, data, smpl = _chunks(wav)
    if len(fmt) < 16 or len(data) % 2 or len(smpl) < 60:
        raise ValueError(f'Incomplete spell sound in {source}')
    codec, channels, rate, _, block, bits = unpack_from('<HHIIHH', fmt)
    if (codec, channels, block, bits) != (1, 1, 2, 16) or rate < 1:
        raise ValueError(f'Expected 16-bit mono PCM in {source}')
    loops, _, _, mode, start, end = unpack_from('<6I', smpl, 28)
    if loops != 1 or mode != 0 or not rate <= start < end < len(data) // 2:
        raise ValueError(f'Expected one forward loop after the opening second in {source}')
    samples = array('h')
    samples.frombytes(data)
    if byteorder != 'little':
        samples.byteswap()
    result = _balance(samples, rate, start, end + 1)  # smpl end is inclusive.
    if byteorder != 'little':
        result.byteswap()
    data[:] = result.tobytes()
    destination.write_bytes(wav)
