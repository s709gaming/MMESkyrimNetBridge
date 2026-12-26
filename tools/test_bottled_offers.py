"""Check the bottle ForceGreet and both purchase routes in the built English ESP."""
from collections import defaultdict
from itertools import product
from pathlib import Path
import re
from struct import pack
import sys

from localization.common import ROOT, fields, records
from test_patron_lines import matches


def local(number):
    return pack('<I', 0x02000000 | number)


def check(path):
    scripts = ROOT / 'Source/Scripts'
    source = (scripts / 'MMEBottleDialogue.psc').read_text(encoding='utf-8')
    lines = re.findall(r'lineID == (\d+)\s+Return MMELocalization.Text\("([^"]+)"\)', source)
    assert [int(i) for i, _ in lines] == list(range(1, 51)), 'Broken bottle dialogue index'
    pools = [[text.encode() + b'\0' for _, text in lines[i:i+5]] for i in range(0, 50, 5)]
    assert all(len(set(pool)) == 5 for pool in pools)
    assert all(b'{Gold}' in text and b'bottle' in text.lower() for text in pools[0] + pools[5])
    assert all(b'{Milk}' in text for text in pools[0])
    assert all(text.count(b'{Count}') == 1 for text in pools[5])
    callback = (scripts / 'MMEBottleChoiceLine.psc').read_bytes()
    assert b'Scriptname MMEBottleChoiceLine' in callback and b'Int Property Decision Auto' in callback
    assert b'Function Fragment_0(ObjectReference' in callback and b'host.BottleChoice(' in callback

    data, topics = {}, defaultdict(list)
    for sig, header, body in records(path.read_bytes()):
        key = header[12:16]
        assert key not in data, ('Duplicate FormID', key.hex())
        data[key] = list(fields(body))
        if sig == b'INFO':
            topics[dict(data[key]).get(b'TPIC')].append(key)

    def values(key, field):
        return [v for name, v in data[key] if name == field]

    def one(key, field):
        value, = values(key, field)
        return value

    quest, package, branch, greeting = map(local, (0x800, 0xF94, 0xF98, 0xF99))
    assert b'MMEPatronEncounterPlayerAlias' in one(quest, b'VMAD')
    assert values(quest, b'ALID') == [b'Player\0', b'Maid\0', b'Patron\0']
    for gate in (0xF95, 0xF96, 0xF97):
        assert one(local(gate), b'FNAM') == b's' and one(local(gate), b'FLTV') == bytes(4)
    assert one(package, b'QNAM') == one(branch, b'QNAM') == quest
    assert one(package, b'PKCU') == pack('<III', 20, 0x3C1C4, 18)
    assert one(package, b'PTDA') == pack('<III', 0, 0x14, 0)
    assert one(package, b'PDTO') == bytes(4) + greeting
    assert one(branch, b'DNAM') == pack('<I', 2) and one(branch, b'SNAM') == greeting
    assert one(greeting, b'EDID') == b'MMEExt_BottleGreeting\0'
    assert topics[greeting] == [local(0xF9A + n) for n in range(10)], 'Native quote binding changed'

    def verify_topic(topic, decision, size, group):
        assert one(topic, b'QNAM') == quest and len(topics[topic]) == size
        assert values(topic, b'BNAM') == ([] if decision is None else [branch])
        previous = bytes(4)
        for index, key in enumerate(topics[topic]):
            info = dict(data[key])
            assert info.get(b'PNAM', bytes(4)) == previous
            previous = key
            flags = int.from_bytes(info[b'ENAM'][:2], 'little')
            assert flags & 0x200 and flags & 2 and bool(flags & 32) == (index % group == group-1)
            assert bool(flags & 1) == (decision in (1, 2)) and bool(flags & 128) == (decision == 0)
            if decision is None:
                assert b'VMAD' not in info, 'Paid reply must not trigger a second transaction'
            else:
                vm = info[b'VMAD']
                assert b'MMEBottleChoiceLine' in vm and b'Fragment_0' in vm
                assert b'Decision\x03\x01' + pack('<I', decision) in vm

    verify_topic(greeting, 0, 10, 1)
    for role in range(2):
        paid = local(0xFB0 + role * 8)
        verify_topic(paid, None, 5, 5)
        assert one(paid, b'SNAM') == b'SCEN'
        assert [one(k, b'NAM1') for k in topics[paid]] == pools[role * 5 + 2]
        buy, decline = values(topics[greeting][role * 5], b'TCLT')
        verify_topic(buy, 1, 5, 1)
        verify_topic(decline, 2, 25, 5)

    for pick, yes, no in product(range(11), range(6), range(6)):
        gates = {0xF95: yes, 0xF96: no, 0xF97: pick}

        def allowed(key, alias=2):
            return matches(values(key, b'CTDA'), gates, alias)

        def chosen(topic):
            assert not any(allowed(k, 1) for k in topics[topic])
            return [k for k in topics[topic] if allowed(k)]

        assert not allowed(package, 1)
        active = chosen(greeting) if allowed(package) else []
        if not (yes and no and pick):
            assert not active
            continue
        assert active == [local(0xF99 + pick)]
        start = 0 if pick <= 5 else 5
        ask = active[0]
        buy, decline = values(ask, b'TCLT')
        assert one(ask, b'TWAT') == decline
        fallback = one(ask, b'NAM1').lower()
        assert b'bottle' in fallback and b'milk' in fallback and b'{' not in fallback
        assert (b'all' in fallback) == (start == 5)
        accept, = chosen(buy)
        assert one(accept, b'RNAM') == pools[start+1][yes-1]
        assert one(accept, b'NAM1') == b'Let me count out the gold.\0'
        refused = chosen(decline)
        assert {one(k, b'RNAM') for k in refused} == {pools[start+3][no-1]}
        assert [one(k, b'NAM1') for k in refused] == pools[start+4]
        assert len(chosen(local(0xFB0 if start == 0 else 0xFB8))) == 5
    print('PASS: 50 bottle lines, 250 active and 146 inactive routes, buyer aliases and paid replies')


if __name__ == '__main__':
    check(Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'MME Extensions - Patron Encounters.esp')
