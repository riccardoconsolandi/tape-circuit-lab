"""The Flutter package card is tested on the catalog exactly as the API serves it."""
import json
from pathlib import Path

from app.physical.packages import CATALOG

FIXTURE = Path(__file__).resolve().parents[2] / 'frontend/test/fixtures/packages.json'


def test_flutter_fixture_matches_served_catalog():
    assert json.loads(FIXTURE.read_text()) == json.loads(json.dumps(CATALOG))
