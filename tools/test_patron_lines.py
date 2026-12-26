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

def matches(rules, values, alias=None):
    ops = {0: operator.eq, 1: operator.ne, 3: operator.ge}
    for rule in rules:
        key = int.from_bytes(rule[12:15], 'little')
        predicate = unpack_from('<H', rule, 8)[0]
        if predicate == 566:  # GetIsAliasRef
            assert alias is not None and rule[20:24] == bytes(4)
            actual = int(alias == key)
        else:
            assert predicate == 74  # GetGlobalValue
            actual = values[key]
        if not ops[rule[0] >> 5](actual, unpack_from('<f', rule, 4)[0]):
            return False
    return True

requests = [
    ['FeedAsk', 'FeedReply', 'FeedConfirm'],
    ['ShowAsk', 'ShowReply', 'ShowConfirm'],
    ['SexAsk', 'SexReply', 'SexConfirm'],
    ['FreeSexAsk', 'FreeSexReply', 'SexConfirm'],
]

def check_requests(path, pools):
    data = {h[12:16]: list(fields(body)) for sig, h, body in records(path.read_bytes())}
    def local(id):
        return pack('<I', 0x02000000 | id)
    def values(id, field):
        return [v for name, v in data[id] if name == field]

    for slot in range(4):
        offer, walk, path_to_maid = (local(start + slot) for start in (0xE10, 0xE20, 0xE24))
        quest, = values(path_to_maid, b'QNAM')
        assert values(walk, b'PNAM') == [path_to_maid, quest]
        assert values(walk, b'ALID')[-1] == pack('<I', 2)
        assert values(path_to_maid, b'PLDT') == [pack('<III', 8, 1, 120)]
        assert values(offer, b'PNAM') == [quest]
        assert values(offer, b'ALID')[2:] == [pack('<I', i) for i in (2, 1, 2)]
        assert values(offer, b'HTID') == [pack('<I', i) for i in (1, 2, 1)]
        topics = values(offer, b'DATA')
        assert len(topics) == 3
        suffix = ['', 'Second', 'Third', 'Fourth'][slot]
        for turn, key in enumerate(topics):
            assert values(key, b'QNAM') == [quest]
            assert values(key, b'EDID') == [f'MMEExt_PatronRequestLine{turn}{suffix}\0'.encode()]

    package = local(0xE00)
    assert values(package, b'PKCU') == [pack('<III', 20, 0x3C1C4, 18)]
    assert values(package, b'PTDA') == [pack('<III', 0, 0x14, 0)]
    assert values(package, b'QNAM') == [local(0x800)]
    assert values(package, b'PLDT') == [pack('<III', *loc) for loc in (
        (0, 0x14, 500), (0, 0x14, 5000), (12, 0, 5000), (0, 0x14, 160)
    )]
    assert values(package, b'PDTO')[0] == bytes(4) + local(0x901)
    assert values(local(0x900), b'DNAM') == [pack('<I', 2)]  # blocking
    assert values(local(0x900), b'SNAM') == [local(0x901)]
    topics = {group[0][1][b'TPIC']: group for group in groups(path, b'MMEPatronChoiceLine')}
    assert len(topics) == 7 and sum(map(len, topics.values())) == 175
    for key in topics:
        assert values(key, b'BNAM') == [local(0x900)]
        assert values(key, b'QNAM') == [local(0x800)]
    def selected(key, state, alias=2):
        return [(form, info) for form, info, rules in topics[key] if matches(rules, state, alias)]
    def lines(chosen, decision, expected):
        assert [i[b'NAM1'] for _, i in chosen] == pools[expected]
        assert len(set(pools[expected])) == 5
        for form, info in chosen:
            assert b'Decision\x03\x01' + pack('<I', decision) in info[b'VMAD']
            assert b'Fragment_0' in info[b'VMAD']
            assert bool(info[b'ENAM'][0] & 1) == (decision != 0)
            assert bool(info[b'ENAM'][0] & 128) == (decision == 0)
    for service, (ask, reply, confirm) in enumerate(requests):
        for price in (0,1,2):
            if service == 1:
                ask, reply, confirm = requests[service] if price else ('FreeShowAsk', 'FreeShowReply', 'FreeShowConfirm')
            for yes in range(6):
                for no in range(6):
                    state = {0xE01:yes, 0xE02:no, 0xF90:service, 0xF80:price}
                    valid = bool(yes and no)
                    assert matches(values(package, b'CTDA'), state, 2) == valid
                    assert not matches(values(package, b'CTDA'), state, 1)
                    assert not selected(local(0x901), state, 1)
                    greeting = selected(local(0x901), state)
                    if not valid:
                        assert not greeting
                        continue
                    lines(greeting, 0, ask)
                    links, = {tuple(values(form, b'TCLT')) for form, _ in greeting}
                    accept, decline = links
                    assert all(i[b'TWAT'] == decline for _, i in greeting)
                    for decision, topic, prompts, variant, responses in (
                        (1, accept, reply, yes, confirm), (2, decline, 'Decline', no, 'DeclineReply')
                    ):
                        chosen = selected(topic, state)
                        lines(chosen, decision, responses)
                        assert {i[b'RNAM'] for _, i in chosen} == {pools[prompts][variant-1]}
                        assert not selected(topic, state, 1)

def check(root):
    # Compare the shipped lines to their authored pools independently of the builder's routing.
    source = (ROOT/'tools/patron-encounter-builder/PatronLines.cs').read_text(encoding='utf-8')
    pools = {name: [line.encode() + b'\0' for line in re.findall(r'"([^"]+)"', body)]
             for name, body in re.findall(r'string\[\] (\w+) = \[(.*?)\];', source, re.S)}
    routes = [
        ['Opening', 'FeedRequest', 'FeedReply', 'FeedAfter', 'FeedClose'],
        ['Opening', 'ShowRequest', 'ShowReply', 'ShowAfter', 'ShowClose'],
        ['Opening', 'SexRequest', 'SexReply', 'SexAfter', 'SexClose'],
        ['Opening', 'FreeSexRequest', 'FreeSexReply', 'SexAfter', 'FreeSexClose'],
    ]
    for pool, lines in pools.items():
        if pool.startswith('Free'):
            assert not any(re.search(rb'\b(?:septims?|coin|paid|purchase|pay|tips?|charge|purse|cost extra)\b', line, re.I) for line in lines), pool
        assert not any(re.search(rb'\b(?:agricultural|academic|research|arts|endurance)\b', line, re.I) for line in lines), pool
    manual, = groups(root/'MMEAlert.esp', b'Fragment_OfferEnd')
    assert len(manual) == 10
    for price in (1, 2):
        choices = [info for _, info, rules in manual if matches([r for r in rules if r[12:15] == b'\xd8\x0f\0'], {0xFD8:price})]
        assert len(choices) == len({i[b'NAM1'] for i in choices}) == 5
        assert [i[b'NAM1'] for i in choices] == pools['ManualLead']
        assert all(b'Fragment_OfferEnd' in i[b'VMAD'] and i[b'ENAM'][0] & 1 for i in choices)
        prompt, = {i[b'RNAM'].rstrip(b'\0') for i in choices}
        assert prompt == b'Are you thirsty? How about a sip from my juicy melons' + (b' for a few septims?' if price == 2 else b'?')

    path = root/'MME Extensions - Patron Encounters.esp'
    check_requests(path, pools)
    topics = groups(path, b'SpokenLine')
    assert len(topics) == 32 and sum(map(len, topics)) == 820
    seen = set()
    for topic in topics:
        slot = int.from_bytes(topic[0][2][0][12:15], 'little') % 16
        turn = topic[0][1][b'VMAD'].split(b'Turn\x03\x01')[1][0]
        patron_first = int.from_bytes(topic[0][1][b'TPIC'][:3], 'little') >= 0xE30
        assert (slot, turn, patron_first) not in seen
        seen.add((slot, turn, patron_first))
        for _, info, _ in topic:
            assert int.from_bytes(info[b'ENAM'][:2], 'little') & 512  # Force subtitles
            vm = info[b'VMAD']
            text = info[b'NAM1'][:-1]
            assert b'SpokenLine\x02\x01' + pack('<H',len(text)) + text in vm
            assert b'Turn\x03\x01' + pack('<I',turn) in vm
            assert b'Fragment_0' in vm and b'Fragment_1' in vm
        for price in range(3):
            for kind in range(5 if turn >= 3 else 4):
                values = {0xF80+slot:price, 0xF90+slot:kind}
                chosen = [i[b'NAM1'] for _, i, rules in topic if matches(rules, values)]
                assert len(chosen) == len(set(chosen)) == 5, (slot, turn, kind, price, chosen)
                if patron_first:
                    expected = requests[kind][turn]
                    if kind == 1 and price == 0:
                        expected = 'Free' + expected
                    assert chosen == pools[expected]
                    continue
                expected = routes[kind][turn] if kind < 4 else ['SplashAfter', 'ShowClose'][turn-3]
                if price == 0 and kind in (1,4) and turn >= 2:
                    expected = 'Free' + expected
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
    assert seen == {(slot, turn, reverse) for slot in range(4) for reverse in (False, True)
                    for turn in range(3 if reverse else 5)}
    print('PASS: 300 ForceGreet choice combinations, 132 inactive combinations, four pairs, 408 scene selections, 820 subtitle bindings')

if __name__ == '__main__':
    check(Path(sys.argv[1]) if len(sys.argv)>1 else ROOT)
