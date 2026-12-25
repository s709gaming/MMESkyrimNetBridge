"""Combat overrides for the local Milk Magic test plugin."""

from struct import pack


TARGET = 0x01000833  # Private keyword. Each caster has a separate linked enemy.
USE_MAGIC = 0x504F5
TRAVEL = 0x16FAA


def sub(tag, data=b''):
    if isinstance(data, str):
        data = data.encode('ascii') + b'\0'
    return pack('<4sH', tag.encode('ascii'), len(data)) + data


def start(name):
    # Combat interrupt, running speed, no daily limit. Skyrim can switch
    # packages when this cast ends or the target is lost.
    return (sub('EDID', 'MMEMage' + name)
            + sub('PKDT', pack('<I4BHH', 0x100000, 18, 4, 2, 0, 0, 0))
            + sub('PSDT', pack('<bbBbb3xi', -1, -1, 0, -1, -1, 0)))


def parameter(name, value):
    if name in ('TargetSelector', 'SingleRef', 'Location'):
        key = 'PLDT' if name == 'Location' else 'PTDA'
        data = pack('<III', *value)
    else:
        key = 'CNAM'
        data = pack({'Float': '<f', 'Int': '<i', 'Bool': '<?'}[name], value)
    return sub('ANAM', name) + sub(key, data)


def template(form, version, indices, values):
    assert len(indices) == len(values)
    result = sub('PKCU', pack('<III', len(values), form, version))
    result += b''.join(parameter(*pair) for pair in values)
    result += b''.join(sub('UNAM', bytes([i])) for i in indices)
    result += sub('XNAM', bytes([max(indices) + 1]))
    for event in ('POBA', 'POEA', 'POCA'):
        result += sub(event) + sub('INAM', bytes(4)) + sub('PDTO', bytes(8))
    return result


def cast(name, spell, order, seconds):
    # HasLinkedRef runs on the caster. Package inputs resolve only after
    # selection, so the native guard chooses the order with the current range.
    body = start(name)
    # UseMagic can idle after the last repetition while its conditions
    # still match. Keep orders interruptible for sustained fights.
    gap = (0.35, 0.65) if seconds else (2.1, 2.6)
    body += sub('CTDA', pack('<B3xf6I', 0, 1, 362, order, 0, 0, 0, 0xFFFFFFFF))
    return body + template(USE_MAGIC, 1, range(2, 13), (
        ('Location', (12, 0, 500)), ('TargetSelector', (1, spell, 0)),
        ('SingleRef', (3, TARGET, 0)), ('Bool', True),  # hold when obstructed
        ('Float', seconds), ('Float', seconds), ('Float', gap[0]), ('Float', gap[1]),
        # Keep the same spell ready between casts. A target or range change
        # can still end this sequence immediately.
        ('Int', 256), ('Int', 256), ('Bool', False),
    ))


def packages():
    """Return full FormID and PACK body pairs in combat override priority order."""
    # Close on the linked enemy until a shot opens. Stop short of contact.
    move = start('Reposition') + template(TRAVEL, 3, (0, 2, 4), (
        ('Location', (6, TARGET, 100)), ('Bool', False), ('Bool', False),
    ))
    # Allow wind-up and outfit changes before the 7.5 s attack channel.
    return [
        (0x01000830, cast('Spray', 0x01000821, 0x01000834, 9.4)),
        (0x01000831, cast('Lance', 0x0100082A, 0x01000835, 0)),
        (0x01000832, move),
    ]
