"""Render the packaged Milk Magic event rules with SkyrimNet's local preview."""
from pathlib import Path
import json
import time
from urllib.request import Request, urlopen


def preview(action, body=None):
    request = Request('http://127.0.0.1:8080/prompts?api=' + action,
                      data=json.dumps(body).encode() if body else None,
                      headers={'Content-Type': 'application/json'})
    with urlopen(request, timeout=10) as response:
        result = json.load(response)
    assert result['success'], result.get('error')
    return result


def compare_events(observer, events):
    # The preview supplies an actor but no scene. Format the same snapshot with
    # SkyrimNet, the source template and the winning installed template.
    scene = dict(short_lived_events=events)
    template = Path(__file__).with_name('component_recent_events.prompt').read_text()
    # Indent object literals so adjacent closing braces cannot end an Inja tag.
    content = ('{% set scene = ' + json.dumps(scene, indent=1) + ' %}\n'
               '{% for event in scene.short_lived_events %}\n'
               '- {{ format_event(event, "recent_events") }}\n'
               '{% endfor %}\n===MME===\n' + template + '\n===MME===\n'
               + r'{{ render_template("components\\context\\component_recent_events", '
               + json.dumps(dict(scene=scene), indent=1) + ') }}')
    result = preview('render-template-preview',
                     dict(actorUUID=observer['uuid'], content=content))['renderedContent']
    before, local, installed = ([s.strip() for s in part.splitlines() if s.strip()]
                                for part in result.split('===MME==='))
    assert len(before) == len(local) == len(events), (before, local)
    assert local == installed, ('Missing or shadowed component', local, installed)
    return before, installed


def check_motion(event, actual):
    data = event['data']
    assert data['actor'] in actual, actual
    if data['spell_editor_id'] in ('MMESpraySpell4', 'MMESpraySpell40'):
        assert 'squeezed out' in actual and 'breast milk' in actual, actual
        assert not any(side in actual for side in ('both breasts', 'left breast', 'right breast')), actual
    else:
        assert 'squeezed both breasts' in actual, actual


def check_recent(player, maid, weapon):
    cases = (
        (4, 'Milk Spray', 'steady stream'),
        (33, 'Milk Spray', 'steady stream'),
        (34, 'Milk Spray Aid', 'meant to heal'),
        (40, 'Milk Blast', 'high-pressure burst'),
        (42, 'Milk Blast', 'high-pressure burst'),
        (54, 'Milk Show', ''),
        # A similar title or a prefix match must never claim a different spell.
        (400, 'Milk Blast', ''),
        (None, 'Healing', ''),
    )
    for source in (player, maid):
        uid = int(source['uuid'], 16)
        events = []
        for number, name, phrase in cases:
            data = dict(actor=source['name'], spell=name,
                        spell_editor_id=f'MMESpraySpell{number}' if number else 'Healing',
                        spell_id=weapon + number - 4 if number and number < 100 else 0x12fcc)
            events.append(dict(source_uuid=uid, type='spell_cast', data=data,
                               timestamp=int(time.time() * 1000), originatingActor=uid))
        before, after = compare_events(maid, events)
        for event, original, actual, (_, name, phrase) in zip(events, before, after, cases):
            if not phrase:
                assert actual == original, (original, actual)
                continue
            check_motion(event, actual)
            assert phrase in actual and 'spell' not in actual and ' cast ' not in actual, actual
            assert not any(w in actual for w in (' killed ', ' heals ', ' hit ')), actual
            assert original.rsplit(' (', 1)[-1] == actual.rsplit(' (', 1)[-1], (original, actual)
    # A later conversation sees these rows even without a hit as its trigger.
    # Keep the duration and actor names. The contact itself proves no outcome.
    source, target = int(player['uuid'], 16), int(maid['uuid'], 16)
    events = []
    for offset in (0, 29, 30, 36, 38, 50, None):
        hit = dict(aggressor=player['name'], target=maid['name'],
                   weapon_id=weapon + offset if offset is not None else 0, projectile_id=0, flags=[])
        events.append(dict(source_uuid=source, type='hit', data=hit, originatingActor=source,
                           targetActor=target, timestamp=int(time.time() * 1000)))
    before, after = compare_events(maid, events)
    for original, actual in zip(before[:-1], after[:-1]):
        assert ' hit ' in original and actual == original.replace(' hit ', ' splashed '), (original, actual)
        assert 'heals' not in actual and 'playful' not in actual, actual
    assert before[-1] == after[-1], after
    print('Recent events passed for player and NPC casts, milk contacts and unrelated events.')


def check_live():
    """Compare the current scene's default cast labels with the installed template."""
    actors = preview('nearby-actors-preview&radius=1150')['actors']
    player = next(a for a in actors if a['isPlayer'])

    body = dict(actorUUID=player['uuid'], content='{{ get_short_lived_events_by_type("spell_cast") }}')
    casts = json.loads(preview('render-template-preview', body)['renderedContent'])
    phrases = {'MMESpraySpell4': 'steady stream', 'MMESpraySpell33': 'steady stream',
               'MMESpraySpell40': 'high-pressure burst', 'MMESpraySpell42': 'high-pressure burst',
               'MMESpraySpell34': 'meant to heal'}
    events = [e for e in casts if e['data'].get('spell_editor_id') in phrases]
    if not events:
        raise SystemExit('No active Milk Magic cast. Retry immediately after firing.')
    before, after = compare_events(player, events)
    for e, original, actual in zip(events, before, after):
        print('SkyrimNet', original)
        print('Installed', actual)
        check_motion(e, actual)
        assert phrases[e['data']['spell_editor_id']] in actual and ' cast ' not in actual, actual


if __name__ == '__main__':
    from argparse import ArgumentParser
    args = ArgumentParser(description=check_live.__doc__)
    args.add_argument('--live', action='store_true', required=True)
    args.parse_args()
    check_live()
