"""Only combat behavior is overridden. Leave each follower's normal packages alone."""
from struct import pack


def aliases(package_ids):
    """Return QUST 0x840 and FLST 0x841 bodies, with PACKs in priority order."""
    package_ids = tuple(package_ids)
    if not package_ids or len(set(package_ids)) != len(package_ids):
        raise ValueError('Milk Magic needs a nonempty list of distinct combat packages')

    def field(tag, value=b''):
        if isinstance(value, int):
            value = pack('<I', value)
        elif isinstance(value, str):
            value = value.encode('ascii') + b'\0'
        return pack('<4sH', tag, len(value)) + value

    forms = field(b'EDID', 'MMEMageCombatOverrides')
    for item in package_ids:
        forms += field(b'LNAM', item)

    # Start on demand so existing saves need no start-game-enabled quest or SEQ.
    quest = field(b'EDID', 'MMEMageCombat')
    quest += field(b'DNAM', pack('<HBB8x', 0, 90, 46)) + field(b'NEXT') + field(b'ANAM', 20)
    for slot in range(1, 20):  # MME's player slot is never used here.
        quest += field(b'ALST', slot) + field(b'ALID', f'MilkMage{slot:02d}')
        # Optional + Allow Reserved. No reservation, essential or protection flags.
        quest += field(b'FNAM', 0x202) + field(b'ECOR', 0x01000841)
        quest += field(b'VTCK', 0) + field(b'ALED')
    return quest, forms
