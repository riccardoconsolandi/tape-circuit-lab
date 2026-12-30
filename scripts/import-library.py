"""Copy the complete records of the component collection into library/components.

    python scripts/import-library.py /path/to/tape-circuit-lab-library/data

Run it again whenever the collection changes: the shipped files are rewritten from scratch.
A record is left out when it is generic, when a number or pinout of it comes from an
unofficial copy, when its datasheet was not read, or when what its family needs is missing.
"""
import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'backend'))
from app import library  # noqa: E402

FAMILIES = ('diodes-bjt', 'jfet-mosfet', 'passive', 'opamps', 'analog-power', 'tubes-transformers',
            'electroacoustic', 'digital-sensors', 'electromechanical')
# These families can be consulted even when datasheet details are missing.
CONSULTABLE = ('tubes-transformers', 'electroacoustic', 'digital-sensors', 'electromechanical')
NUMBERS = ('min', 'typ', 'max')


def quantities(record):
    for group in library._QUANTITIES:
        yield from record.get(group, {}).values()
    for package in record.get('packages', []):
        yield from package.get('ratings', {}).values()


def incomplete(record, family):
    """Why the record stays out, or None."""
    if record.get('record_type') == 'generic':
        return 'generic'
    sources = {s['id']: s for s in record.get('sources', [])}
    read = [s for s in sources.values() if s.get('access') == 'read']
    if not read:
        return 'datasheet not read'
    if family == 'electromechanical':
        return None if any(s.get('official') is True for s in read) else 'unofficial source'
    numbered = any(any(k in q for k in NUMBERS) for q in quantities(record))
    if family in CONSULTABLE:
        # A maker's own page is not always the only copy: unofficial ones are marked by the collectors.
        # Valves and old transformers survive only as archive copies of the maker's sheet: they are
        # shipped, and the source of each says it is not official.
        if family != 'tubes-transformers' and all(s.get('official') is False for s in sources.values()):
            return 'unofficial source'
        return None if numbered else 'no numbers'
    used = {q.get('source') for q in quantities(record)} | {p.get('source') for p in record.get('packages', [])}
    if any(sources.get(u, {}).get('official') is False for u in used) or all(
            s.get('official') is False for s in sources.values()):
        return 'unofficial source'
    if not any(any(k in q for k in NUMBERS) for q in quantities(record)):
        return 'no numbers'
    bodies = [p for p in record.get('packages', []) if len(p.get('body_mm') or ()) == 3]
    if not bodies:
        return 'no body drawing'
    electrical = record.get('electrical_characteristics', {})
    if record['kind'] in ('D', 'Q', 'J', 'M'):
        if not any(p.get('terminal_map') and p.get('pinout_status') == 'documented' for p in record['packages']):
            return 'no documented pinout'
    if family in ('opamps', 'analog-power'):
        if not (record.get('absolute_maximum_ratings') and electrical and any(p.get('pins') for p in bodies)):
            return 'no limits or pinout'
    return None


_PINS = {1: ('', 'IN-', 'IN+', 'V-', '', 'OUT', 'V+', ''),
         4: ('OUT1', 'IN1-', 'IN1+', 'V+', 'IN2+', 'IN2-', 'OUT2', 'OUT3', 'IN3-', 'IN3+', 'V-', 'IN4+', 'IN4-',
             'OUT4')}


def as_amplifier(record):
    """The collection files singles as ideal U parts and quads with no kind: the program holds both
    as A parts, with one terminal per pin, when the pins are the standard ones."""
    if record.get('subtype') != 'voltage-feedback' or record.get('kind') not in ('U', 'none'):
        return record
    for count, wanted in _PINS.items():
        fit = [p for p in record.get('packages', [])
               if len(p.get('pins', [])) == len(wanted) and p.get('pinout_status') == 'documented' and all(
                   not name or pin['name'].upper() == name and pin['number'] == n
                   for n, (pin, name) in enumerate(zip(p['pins'], wanted), 1))]
        if fit:
            keys = 'abcdefghijklmn'[:len(wanted)]
            for package in record['packages']:
                package.pop('terminal_map', None)
            for package in fit:
                package['terminal_map'] = {key: n for n, key in enumerate(keys, 1)}
            return record | {'kind': 'A'}
    return record


def partial_names(folder):
    """The collectors' own list of records that lack something the datasheet does give. A figure
    the datasheet never states does not make a record partial, so numbers alone cannot tell."""
    readme = folder / 'README.md'
    if not readme.exists() or '## Parziali' not in (text := readme.read_text(encoding='utf-8')):
        return set()
    return set(re.findall(r'^- ([\w.-]+):', text.split('## Parziali')[1].split('##')[0], re.MULTILINE))


def main(data):
    data = Path(data)
    target = ROOT / 'library' / 'components'
    schema = data.parent / 'schema' / 'component.schema.json'
    (ROOT / 'library' / 'component.schema.json').write_text(schema.read_text(encoding='utf-8'), encoding='utf-8')
    library._validator.cache_clear()
    seen = set()
    for family in FAMILIES:
        kept, left = [], Counter()
        partial = set() if family in CONSULTABLE else partial_names(data / family)
        for path in sorted((data / family).glob('*.json')):
            for record in json.loads(path.read_text(encoding='utf-8')).get('records', []):
                if family == 'opamps':
                    record = as_amplifier(record)
                why = 'listed as partial' if record['name'] in partial else incomplete(record, family)
                if not why:
                    try:
                        library.check(record)
                    except ValueError as error:
                        why = f'refused: {error}'
                if not why and record['id'] in seen:
                    why = 'duplicate id'
                if why:
                    left[why] += 1
                    continue
                seen.add(record['id'])
                kept.append(record)
        kept.sort(key=lambda r: r['id'])
        rows = ',\n'.join(json.dumps(r, ensure_ascii=False, separators=(',', ':')) for r in kept)
        (target / f'{family}.json').write_text(
            '{"schema_version":"0.2","records":[\n' + rows + '\n]}\n', encoding='utf-8')
        print(f'{family}: {len(kept)} shipped, left out {dict(left)}')
    print(f'total {len(seen)}')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
