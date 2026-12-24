"""Read the actual INFO groups, including their selection conditions and subtitle bindings."""
from collections import defaultdict
from pathlib import Path
from struct import unpack_from, pack
import operator
import re
import sys

from localization.common import ROOT, fields, records

def groups(path, callback):
    topics = defaultdict(list)
    ids = set()
    for sig, header, body in records(path.read_bytes()):
        if sig == b'TES4':
            continue
        key = header[12:16]
        assert key not in ids, (path, key)
        ids.add(key)
        if sig != b'INFO' or callback not in body:
            continue
        info = dict(fields(body))
        topic = topics[info[b'TPIC']]
        rules = [value for name, value in fields(body) if name == b'CTDA']
        assert info.get(b'PNAM', bytes(4)) == (topic[-1][0] if topic else bytes(4))
        topic.append((key, info, rules))

    for topic in topics.values():
        assert len(topic) % 5 == 0
        for index, (_, info, rules) in enumerate(topic):
            flags = int.from_bytes(info[b'ENAM'][:2], 'little')
            assert flags & 2 and bool(flags & 32) == (index % 5 == 4)
            assert rules == topic[index - index % 5][2]
    return topics.values()

def matches(rules, values):
    ops = {0: operator.eq, 1: operator.ne, 3: operator.ge}
    for rule in rules:
        assert rule[8:10] == pack('<H', 74)  # GetGlobalValue
        key = int.from_bytes(rule[12:15], 'little')
        if not ops[rule[0] >> 5](values[key], unpack_from('<f', rule, 4)[0]):
            return False
    return True

def check(root):
    # Compare the shipped lines to their authored pools independently of the builder's routing.
    source = (ROOT/'tools/patron-encounter-builder/PatronLines.cs').read_text(encoding='utf-8')
    pools = {name: [line.encode() + b'\0' for line in re.findall(r'"([^"]+)"', body)]
             for name, body in re.findall(r'string\[\] (\w+) = \[(.*?)\];', source, re.S)}
    routes = [
        ['Opening', 'FeedRequest', 'FeedReply', 'FeedAfter', 'FeedClose'],
        ['Opening', 'ShowRequest', 'ShowReply', 'ShowAfter', 'ShowClose'],
        ['Opening', 'SexRequest', 'SexReply', 'SexAfter', 'SexClose'],
        ['Opening', 'SexRequest', 'FreeSexReply', 'SexAfter', 'FreeSexClose'],
    ]
    manual, = groups(root/'MMEAlert.esp', b'Fragment_OfferEnd')
    assert len(manual) == 10
    for price in (1, 2):
        choices = [info for _, info, rules in manual if matches([r for r in rules if r[12:15] == b'\xd8\x0f\0'], {0xFD8:price})]
        assert len(choices) == len({i[b'NAM1'] for i in choices}) == 5
        assert [i[b'NAM1'] for i in choices] == pools['FeedRequest']
        assert all(b'Fragment_OfferEnd' in i[b'VMAD'] and i[b'ENAM'][0] & 1 for i in choices)
        prompt, = {i[b'RNAM'].rstrip(b'\0') for i in choices}
        assert prompt == b'Are you thirsty? How about a sip from my juicy melons' + (b' for a few septims?' if price == 2 else b'?')

    topics = groups(root/'MME Extensions - Patron Encounters.esp', b'SpokenLine')
    assert len(topics) == 20 and sum(map(len, topics)) == 380
    seen = set()
    for topic in topics:
        slot = int.from_bytes(topic[0][2][0][12:15], 'little') % 16
        turn = topic[0][1][b'VMAD'].split(b'Turn\x03\x01')[1][0]
        assert (slot, turn) not in seen
        seen.add((slot, turn))
        for _, info, _ in topic:
            assert int.from_bytes(info[b'ENAM'][:2], 'little') & 512  # Force subtitles
            vm = info[b'VMAD']
            text = info[b'NAM1'][:-1]
            assert b'SpokenLine\x02\x01' + pack('<H',len(text)) + text in vm
            assert b'Turn\x03\x01' + pack('<I',turn) in vm
            assert b'Fragment_0' in vm and b'Fragment_1' in vm
        for price in range(3):
            for kind in range(4):
                values = {0xF80+slot:price, 0xF90+slot:kind}
                chosen = [i[b'NAM1'] for _, i, rules in topic if matches(rules, values)]
                assert len(chosen) == len(set(chosen)) == 5, (slot, turn, kind, price, chosen)
                expected = routes[kind][turn]
                if turn == 0 and price == 1:
                    expected = 'PaidOpening'
                if turn == 4 and kind == 0 and price:
                    expected = 'PaidFeedClose'
                assert chosen == pools[expected], (slot, turn, kind, price, expected)
                if turn == 0:
                    assert all((b'septims' in line) == (price == 1) for line in chosen)
                if turn == 2:
                    assert all((b'septims' in line) == (kind == 2) for line in chosen)
                if turn == 4 and kind == 3:
                    assert all(b'cost extra' not in line and b'charge' not in line for line in chosen)
    assert seen == {(slot, turn) for slot in range(4) for turn in range(5)}
    print('PASS: fixed paid/free prompts, 240 scene selections, 380 subtitle bindings')

if __name__ == '__main__':
    check(Path(sys.argv[1]) if len(sys.argv)>1 else ROOT)
