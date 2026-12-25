"""Check actor direction in SkyrimNet's local preview without requesting dialogue."""
import json
from pathlib import Path
from sys import argv
from urllib.request import Request, urlopen


def preview(action, body=None):
    request = Request('http://127.0.0.1:8080/prompts?api=' + action,
                      data=json.dumps(body).encode() if body else None,
                      headers={'Content-Type': 'application/json'})
    with urlopen(request, timeout=10) as response:
        result = json.load(response)
    assert result['success'], result.get('error')
    return result


weapon = int(argv[1], 16)
actors = preview('nearby-actors-preview&radius=1150')['actors']
player = next(a for a in actors if a['isPlayer'])
others = list({a['name']: a for a in actors if not a['isPlayer'] and a['name'] != player['name']}.values())
if len(others) < 2:
    raise SystemExit("Position two named NPCs within 1150 units for the role previews.")
first, second = others[:2]
assert len({a['name'] for a in (player, first, second)}) == 3
cue = Path(__file__).with_name('0790_mme_spray.prompt').read_text()
# Preview supplies no event. A local Inja variable is invisible to exists().
cue = cue.replace('exists("triggeringEvent")', 'true')
rendered = 0


def render(speaker, kind, source, target, data, mode=None):
    global rendered
    event = dict(type=kind, originatingActor=int(source['uuid'], 16),
                 targetActor=int(target['uuid'], 16), data=data)
    mode = mode or ('transform' if speaker['isPlayer'] else 'full')
    prefix = ('{% set triggeringEvent = ' + json.dumps(event) + ' %}\n'
              '{% set render_mode = "' + mode + '" %}\n')
    body = preview('render-template-preview',
                   dict(actorUUID=speaker['uuid'], content=prefix + cue))['renderedContent'].strip()
    assert 'Milk Lance' not in body and 'weapon' not in body and "'s breast hits" not in body, body
    rendered += 1
    return body


for caster, patient, witness in [(player, first, second), (first, second, player), (second, player, first)]:
    who, whom = caster['name'], patient['name']
    hit = dict(aggressor=who, target=whom, weapon_id=weapon, projectile_id=0, flags=[])
    observed = f'You witnessed {who} spray {whom}'
    received = f'You were sprayed by {who}'
    for actor, role in [(caster, f'You sprayed {whom}'), (patient, received), (witness, observed)]:
        text = render(actor, 'hit', caster, patient, hit)
        assert role in text and not any(x in text for x in ('burns', 'heals', 'playful splash')), text
    for number in (4, 33, 34, 40, 42):
        spell = dict(spell_editor_id=f'MMESpraySpell{number}')
        for actor, role in [(caster, 'You cast it'), (witness, f'You see {who} casting')]:
            text = render(actor, 'spell_cast', caster, patient, spell)
            assert role in text and whom not in text, text
            assert ('meant to heal' in text) == (number == 34), text
            assert ('high-pressure' in text) == (number in (40, 42)), text
            assert ('both breasts' in text) == (number in (4, 33)), text
            assert 'scalding milk burns' not in text and 'milk heals' not in text, text
    for fact, tone in [("It's a playful splash of fresh milk, just for fun.", 'playfully'),
                       (f'The milk heals {whom} in battle.', 'mid-battle'),
                       (f"The milk heals {whom}'s wounds.", 'medicinal'),
                       (f'The scalding milk burns {whom}.', 'witty comeback')]:
        data = dict(narration=f"Twin jets of milk from {who}'s breasts hit {whom}. {fact}")
        reply = render(patient, 'direct_narration', patient, caster, data)
        aside = render(witness, 'direct_narration', patient, caster, data)
        assert received in reply and tone in reply and observed not in reply, reply
        assert observed in aside and tone not in aside, aside
        assert ('warm, cheeky joke' in reply) == ('playful splash' in fact), reply
        data = dict(narration=f"One high-pressure burst of milk from {who}'s breasts hits {whom}. {fact}")
        for actor, role in [(caster, f'You splashed {whom}'), (patient, f'You got a sudden burst of breast milk from {who}'), (witness, f'You witnessed {who} splash {whom}')]:
            text = render(actor, 'direct_narration', patient, caster, data)
            assert role in text and (tone in text) == (actor == patient), text

    for form, marker in [(weapon+36, 'high-pressure'), (weapon+38, 'high-pressure'), (weapon+30, 'meant to heal')]:
        sample = render(patient, 'hit', caster, patient, dict(hit, weapon_id=form))
        assert marker in sample, sample
        assert not any(x in sample for x in ('burns', 'heals', 'playful splash', 'back on both feet')), sample
    splash = dict(narration=f"Twin jets of milk from {who}'s breasts hit {whom}. It's a playful splash of fresh milk, just for fun.")
    sample = render(caster, 'direct_narration', patient, caster, splash)
    assert f'You sprayed {whom}' in sample and 'warm, cheeky joke' in sample, sample
    healed = dict(narration=f"{who} casts Milk Aid. A quick burst of breast milk hits {whom}. The milk heals {whom}'s wounds.")
    sample = render(patient, 'direct_narration', patient, caster, healed)
    assert f'{who} gave you Milk Aid' in sample and 'medicinal' in sample, sample
    aid = dict(narration=f"{who} casts Milk Aid. A quick burst of breast milk hits {whom}. The milk gets {whom} back on both feet.")
    for actor, role in [(caster, f'You gave {whom} Milk Aid'), (patient, 'saved your life'), (witness, f'You witnessed {who} give {whom} Milk Aid')]:
        sample = render(actor, 'direct_narration', patient, caster, aid)
        assert role in sample and 'medicinal' not in sample, sample

assert not render(patient, 'hit', caster, patient, hit, 'thoughts')
assert not render(patient, 'hit', caster, patient, dict(hit, weapon_id=0))
assert not render(patient, 'spell_cast', caster, patient, dict(spell_editor_id='Healing'))
assert not render(patient, 'direct_narration', patient, caster, dict(narration='An ordinary greeting.'))
print(f'{rendered} SkyrimNet previews passed for three speakers, five outcomes and unrelated events.')
