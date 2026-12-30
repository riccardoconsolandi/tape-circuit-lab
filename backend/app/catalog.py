"""Load bundled component records and retain their collection of origin."""

import json
from functools import lru_cache
from pathlib import Path

LIBRARY = Path(__file__).resolve().parents[2] / 'library'


@lru_cache(maxsize=1)
def _catalog():
    records, families = {}, {}
    for path in sorted((LIBRARY / 'components').glob('*.json')):
        for record in json.loads(path.read_text(encoding='utf-8'))['records']:
            records[record['id']] = record
            families[record['id']] = path.stem
    return records, families


def shipped():
    return _catalog()[0]


def electromechanical(record):
    return record.get('origin') == 'catalog' and _catalog()[1].get(record.get('id')) == 'electromechanical'
