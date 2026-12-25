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
others = [a for a in actors if not a['isPlayer']]
if len(others) < 2:
    raise SystemExit("Position two named NPCs within 1150 units for the role previews.")
first, second = others[:2]
assert len({a['name'] for a in (player, first, second)}) == 3
cue = Path(__file__).with_name('0790_mme_spray.prompt').read_text()
# Preview supplies no event. A local Inja variable is invisible to exists().
cue = cue.replace('exists("triggeringEvent")', 'true')


def render(speaker, kind, source, target, data, mode=None):
    event = dict(type=kind, originatingActor=int(source['uuid'], 16),
                 targetActor=int(target['uuid'], 16), data=data)
    mode = mode or ('transform' if speaker['isPlayer'] else 'full')
    prefix = ('{% set triggeringEvent = ' + json.dumps(event) + ' %}\n'
              '{% set render_mode = "' + mode + '" %}\n')
    return preview('render-template-preview',
                   dict(actorUUID=speaker['uuid'], content=prefix + cue))['renderedContent'].strip()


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
            assert ('quick healing burst' in text) == (number == 34), text
            assert ('high-pressure' in text) == (number in (40, 42)), text
    for fact, tone in [("It's a playful splash of fresh milk.", 'suggestive dairy'),
                       (f'The milk heals {whom} in battle.', 'mid-battle'),
                       (f"The milk heals {whom}'s wounds.", 'medicinal'),
                       (f'The scalding milk burns {whom} in battle.', 'indignant')]:
        data = dict(narration=f"Twin jets of milk from {who}'s breasts hit {whom}. {fact}")
        reply = render(patient, 'direct_narration', patient, caster, data)
        aside = render(witness, 'direct_narration', patient, caster, data)
        assert received in reply and tone in reply and observed not in reply, reply
        assert observed in aside and tone not in aside, aside
        data = dict(narration=f"{who} fired Milk Lance at {whom}, one high-pressure burst of breast milk. {fact}")
        for actor, role in [(caster, f'You fired one burst at {whom}'), (patient, f'You took a single blast from {who}'), (witness, f'You witnessed {who} blast {whom} once')]:
            text = render(actor, 'direct_narration', patient, caster, data)
            assert role in text and (tone in text) == (actor == patient), text

    for form, marker in [(weapon+36, 'single blast'), (weapon+38, 'single blast'), (weapon+30, 'meant to heal')]:
        sample = render(patient, 'hit', caster, patient, dict(hit, weapon_id=form))
        assert marker in sample, sample
    for detail in ["'s breast in a continuous stream.", " in a single healing burst."]:
        sample = render(patient,'direct_narration',patient,caster,dict(narration=f"{whom} was hit with Milk Spray from {who}{detail} The milk heals {whom}'s wounds."))
        assert received in sample and 'medicinal' in sample, sample

assert not render(patient, 'hit', caster, patient, hit, 'thoughts')
assert not render(patient, 'hit', caster, patient, dict(hit, weapon_id=0))
assert not render(patient, 'spell_cast', caster, patient, dict(spell_editor_id='Healing'))
assert not render(patient, 'direct_narration', patient, caster, dict(narration='An ordinary greeting.'))
print('118 SkyrimNet previews passed for three speakers, four outcomes and unrelated events.')
