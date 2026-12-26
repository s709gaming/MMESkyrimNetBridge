"""Check actor direction in SkyrimNet's local preview without requesting dialogue."""
import json
from pathlib import Path
from sys import argv
from preview_recent import check_recent, preview


weapon = int(argv[1], 16)
actors = preview('nearby-actors-preview&radius=1150')['actors']
player = next(a for a in actors if a['isPlayer'])
# In some interiors the picker returns just the player. Ask the same preview
# which actors the dialogue decorator currently sees in the room.
if len(actors) < 3:
    content = '{{ get_nearby_npc_list(player.UUID) }}'
    data = preview('render-template-preview', dict(actorUUID=player['uuid'], content=content))
    actors.extend(dict(name=n['name'], uuid=f"{n['UUID']:016X}", isPlayer=False)
                  for n in json.loads(data['renderedContent']))
others = list({a['name']: a for a in actors if not a['isPlayer'] and a['name'] != player['name']}.values())
if len(others) < 2:
    raise SystemExit("Position two named NPCs within 1150 units for the role previews.")
first, second = others[:2]
assert len({a['name'] for a in (player, first, second)}) == 3
cue = Path(__file__).with_name('0790_mme_spray.prompt').read_text()
# Preview supplies no event. A local Inja variable is invisible to exists().
cue = cue.replace('exists("triggeringEvent")', 'true')
rendered = 0


tone = 'Stay in character. Keep it brief and playful. Find a fresh way to make someone chuckle, with innocent words and delightfully naughty implications.'
cast_line = 'Enjoy the absurdity of your own dairy talents.'
watch_line = 'React with amusement to the spectacle unfolding before you.'


def render(speaker, kind, source, target, data, mode=None, template=cue):
    global rendered
    event = dict(type=kind, originatingActor=int(source['uuid'], 16),
                 targetActor=int(target['uuid'], 16), data=data)
    mode = mode or ('transform' if speaker['isPlayer'] else 'full')
    prefix = ('{% set triggeringEvent = ' + json.dumps(event) + ' %}\n'
              '{% set render_mode = "' + mode + '" %}\n')
    body = preview('render-template-preview',
                   dict(actorUUID=speaker['uuid'], content=prefix + template))['renderedContent'].strip()
    assert not any(w in body for w in ('Milk Lance', 'Milk Blast', 'scald', 'burn', 'hot milk', "'s breast hits", 'magic', 'spell', ' casts ')), body
    if body and 'one short, panicked line' not in body:
        assert body.count(tone) == 1, body
    rendered += 1
    return body


def check_role(text, expected):
    assert expected in text, text
    assert (cast_line in text) == (expected == cast_line), text
    assert (watch_line in text) == (expected == watch_line), text


# Simulate a confirmed hit in the preview without editing actor storage.
def hit_state(code, ticket=12):
    return (cue.replace('papyrus_util("GetIntValue", source_id, "MME.Spray.Active", 0)', '12')
            .replace('papyrus_util("GetIntValue", subject, "MME.Spray.Cast", 0)', str(ticket))
            .replace('papyrus_util("GetIntValue", subject, "MME.Spray.Result", 0)', str(code)))


for caster, patient, witness in [(player, first, second), (first, second, player), (second, player, first)]:
    who, whom = caster['name'], patient['name']
    hit = dict(aggressor=who, target=whom, weapon_id=weapon, projectile_id=0, flags=[])
    for number in (4, 33, 34, 40, 42):
        spell = dict(spell_editor_id=f'MMESpraySpell{number}')
        for actor, role in [(caster, cast_line), (witness, watch_line)]:
            text = render(actor, 'spell_cast', caster, patient, spell)
            check_role(text, role)
            assert who in text and whom not in text, text
            assert ('meant to heal' in text) == (number == 34), text
            assert ('high-pressure' in text) == (number in (40, 42)), text
            manual = caster['isPlayer'] and number != 34
            assert ('squeezes both breasts' in text) != manual, text
            assert ('squeezes out' in text) == manual, text
            assert ('steady stream' in text) == (number in (4, 33)), text

    spray = f"Twin jets of milk from {who}'s breasts"
    lance = f"A high-pressure burst of milk from {who}'s breasts"
    aid = f"A burst of breast milk from {who}"
    directions = {
        1: f"Respond to {who} with good humor and a little mischief.",
        2: f"Respond with amused appreciation for {who}'s unusual battlefield medicine.",
        3: "React to the pain and indignity of being attacked with breast milk.",
        4: f"Respond warmly to {who}'s rather personal brand of medicine.",
        5: "React to the delicious irony of what just saved your life.",
    }
    for offset, stem, results in [(0, spray, (1, 2, 3, 4)), (30, aid, (2, 4, 5)), (36, lance, (1, 2, 3, 4))]:
        raw = dict(hit, weapon_id=weapon + offset)
        end = '' if stem == spray else 's'
        facts = {1: f'{stem} hit{end} {whom} in a playful splash.',
                 2: f"{stem} heal{end} {whom}'s wounds mid-battle.",
                 3: f'{stem} blast{end} {whom}.',
                 4: f"{stem} heal{end} {whom}'s wounds.",
                 5: f'{stem} brings {whom} back from the brink of death.'}
        for code in results:
            direction = directions[code]
            if stem == lance and code == 3:
                direction = 'React to the absurd power of a single burst of milk.'
            fact = facts[code]
            current = f"{who} squeezes her breasts. " + fact.replace(stem, stem.split(' from ')[0])
            for message in (current, fact):
                for actor, role in [(caster, cast_line), (patient, direction), (witness, watch_line)]:
                    # A queued reply should still work after a change of templates.
                    text = render(actor, 'direct_narration', patient, caster, dict(narration=message))
                    check_role(text, role)
                    assert message not in text and (direction in text) == (actor == patient), text
            if stem != lance:
                text = render(patient, 'hit', caster, patient, raw, template=hit_state(code))
                if caster['isPlayer'] and stem == spray:
                    assert all(s in text for s in (who, whom, 'breast milk', direction)), text
                    assert 'Twin jets' not in text, text
                else:
                    assert fact in text and direction in text, text

    for offset in (0, 30, 36, 38):
        raw = dict(hit, weapon_id=weapon + offset)
        text = render(patient, 'hit', caster, patient, raw)
        assert who in text and whom in text and 'surprise' in text, text
        assert not any(x in text for x in ('blast', 'wounds', 'playful splash', 'brink of death')), text
        assert ('high-pressure' in text) == (offset in (36, 38)), text
        if caster['isPlayer']:
            assert 'both breasts' not in text and 'Twin jets' not in text, text
    for actor, role in [(caster, cast_line), (witness, watch_line)]:
        text = render(actor, 'hit', caster, patient, hit, template=hit_state(3))
        check_role(text, role)
        expected = f"{who} blasts {whom} with breast milk." if caster['isPlayer'] else f"{spray} blast {whom}."
        assert expected in text and directions[3] not in text, text
    # A Blast hit must not borrow an unrelated Spray result on the same actor.
    raw = dict(hit, weapon_id=weapon + 36)
    text = render(patient, 'hit', caster, patient, raw, template=hit_state(2))
    assert 'surprise' in text and 'wounds' not in text, text
    stale = render(patient, 'hit', caster, patient, hit, template=hit_state(3, ticket=11))
    assert 'surprise' in stale and 'blast' not in stale, stale
    # The bridge sends only a passive fact. A stale slip cannot mute a later cast.
    for actor in (caster, patient, witness):
        assert not render(actor, 'hit', caster, patient, hit, template=hit_state(8))
        for fact in (f"{whom} slipped on breast milk sprayed by {who} and fell to the ground.",
                     f"A high-pressure jet of breast milk from {who} knocked {whom} backward."):
            assert not render(actor, 'mme_spray', caster, patient, dict(description=fact))
    assert 'surprise' in render(patient, 'hit', caster, patient, hit, template=hit_state(8, ticket=11))

lockout = 'papyrus_util("GetIntValue", "none", "MME.Spray.Blocked", 0)'
blocked = cue.replace(lockout, '1')
for actor, expected in [(player, 'failed squeeze'), (second, watch_line)]:
    text = render(actor, 'spell_cast', player, second, dict(spell_editor_id='MMESpraySpell4'), template=blocked)
    assert expected in text and 'Nobody was hit.' in text and second['name'] not in text, text
for number in (4, 40):
    text = render(second, 'spell_cast', player, second, dict(spell_editor_id=f'MMESpraySpell{number}'), template=cue.replace(lockout, '2'))
    assert ('Nobody was hit.' in text) == (number == 40), text
confirmed = hit_state(3).replace(lockout, '1')
impact = dict(hit, aggressor=player['name'], target=first['name'])
assert 'pain and indignity' in render(first, 'hit', player, first, impact, template=confirmed)
# A paid show uses a harmless channel. Only its confirmed splash gets a reply.
paid = dict(narration=f"Twin jets of milk from {first['name']}'s breasts playfully splash {second['name']} during the requested Milk Show.")
for actor, role in [(first,'Tease your freshly splashed customer'),
                    (second,f"Thank {first['name']} with one delighted, cheeky compliment"), (player,'audience participation')]:
    text = render(actor, 'direct_narration', second, first, paid)
    check_role(text,role)
    assert 'medicine' not in text and 'heals' not in text
assert not render(second,'spell_cast',first,second,dict(spell_editor_id='MMESpraySpell54'))
show_hit = dict(hit, weapon_id=weapon+50)
booked = cue.replace('papyrus_util("GetIntValue", source_id, "MMESpray.ShowTicket", 0)', '12').replace('papyrus_util("GetIntValue", subject, "MMESpray.ShowAudience", 0)', '12')
for actor, role in [(first,'Tease your freshly splashed customer'), (second,'one delighted, cheeky compliment'), (player,'audience participation')]:
    text = render(actor,'hit',first,second,show_hit,template=booked)
    assert 'one friendly performance' in text and role in text, text
miss = render(player,'hit',first,second,show_hit,template=booked.replace('12 == booking', '13 == booking'))
assert 'stray splash' in miss and 'asked' not in miss, miss
late = render(second,'hit',first,second,show_hit,template=booked.replace('set booking = 12', 'set booking = 0'))
assert 'playful Milk Show' in late and 'stray' not in late and 'asked' not in late, late
for event in (f"{first['name']} hit {second['name']} with Milk Spray.",
              f"{first['name']} hit {second['name']} with Milk Blast.",
              f"{first['name']} squeezes her breasts. Twin jets of milk hit {second['name']}.",
              f"{first['name']} squeezes her breasts. A high-pressure burst of milk hits {second['name']}."):
    panic = dict(narration=f"{event} Terrified by the breast milk, {second['name']} turned and fled.")
    for actor in (first,second,player):
        text=render(actor,'direct_narration',second,first,panic)
        assert bool(text) == (actor == second) and (not text or 'one short, panicked line' in text), text
for actor in (first, second, player):
    kill = f"{first['name']} squeezed her breasts and killed {second['name']} with a high-pressure blast of breast milk."
    assert not render(actor, 'mme_spray', first, second, dict(description=kill))
# A new blocked press cannot cancel an older queued reply.
queued = dict(narration=f"Twin jets of milk from {player['name']}'s breasts blast {first['name']}.")
text = render(first, 'direct_narration', first, player, queued, template=blocked)
assert 'pain and indignity' in text and 'Nobody was hit.' not in text, text
for grip in (' her left breast', ' her right breast', '', ' her breasts'):
    paired = grip == ' her breasts'
    for blast in (False, True):
        if blast:
            jet = 'Twin high-pressure bursts of milk' if paired else 'A high-pressure burst of milk'
            reaction = 'power of twin bursts' if paired else 'power of a single burst'
        else:
            jet = 'Twin jets of milk' if paired else 'A jet of milk'
            reaction = 'pain and indignity'
        for verb, target, expected in [('blast', first['name'], reaction),
                                       ('heal', first['name'] + "'s wounds", 'Respond warmly')]:
            action = verb if paired else verb + 's'
            fact = f"{player['name']} squeezes{grip}. {jet} {action} {target}."
            for actor, role in [(player, cast_line), (first, expected), (second, watch_line)]:
                text = render(actor, 'direct_narration', first, player, dict(narration=fact), template=blocked)
                check_role(text, role)
                assert 'Nobody was hit' not in text, text
assert not render(patient, 'hit', caster, patient, hit, 'thoughts')
assert not render(patient, 'hit', caster, patient, dict(hit, weapon_id=0))
assert not render(patient, 'spell_cast', caster, patient, dict(spell_editor_id='Healing'))
assert not render(patient, 'direct_narration', patient, caster, dict(narration='An ordinary greeting.'))
assert not render(patient, 'direct_narration', patient, caster, dict(narration='A burst of breast milk from a bottle spills.'))
print(f'{rendered} SkyrimNet previews passed for three speakers, nine outcomes and unrelated events.')

check_recent(player, first, weapon)
