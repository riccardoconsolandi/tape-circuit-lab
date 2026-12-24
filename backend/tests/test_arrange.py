import os
import secrets
import tempfile

import pytest
from starlette.testclient import TestClient

tmp = tempfile.TemporaryDirectory()
os.environ.setdefault('TAPE_DATA', tmp.name)
os.environ.setdefault('TAPE_TOKEN', secrets.token_hex())
from app.arrange import arrange
from app.core import Circuit, lowpass
from app.demos import NAMES, demo
from app.main import app, token


def electrical(circuit):
    drawing = {'x', 'y', 'vertical'}
    return [{k: v for k, v in p.model_dump().items() if k not in drawing} for p in circuit.parts]


@pytest.mark.parametrize('name', list(NAMES))
def test_every_example_keeps_its_circuit_and_gets_separate_positions(name):
    original = demo(name)
    before = original.model_dump()
    tidy = arrange(original)
    assert original.model_dump() == before, 'the input is not modified'
    assert electrical(tidy) == electrical(original)
    assert len({(p.x, p.y) for p in tidy.parts}) == len(tidy.parts)
    assert all(p.x % 20 == 0 and p.y % 20 == 0 for p in tidy.parts), 'on the editor grid'
    assert Circuit.model_validate(tidy.model_dump()) == tidy
    assert arrange(tidy) == tidy, 'arranging twice changes nothing'


def test_rc_reads_from_source_to_output():
    parts = {p.id: p for p in arrange(lowpass()).parts}
    assert parts['V1'].x < parts['R1'].x < parts['C1'].x
    assert parts['R1'].y < parts['C1'].y
    assert parts['V1'].vertical and parts['C1'].vertical and not parts['R1'].vertical


def test_a_supply_goes_above_the_signal():
    circuit = demo('feedback_fuzz')
    parts = {p.id: p for p in arrange(circuit).parts}
    assert parts['V2'].y < parts['V1'].y
    assert parts['R1'].y == parts['V2'].y, 'a resistor on the supply stays with it'


def test_empty_and_unreachable_parts():
    assert arrange(Circuit(parts=[])).parts == []
    circuit = Circuit.model_validate(dict(lowpass().model_dump(), parts=[
        *lowpass().model_dump()['parts'],
        dict(id='R9', a='far', b='farther', value=1)]))
    parts = {p.id: p for p in arrange(circuit).parts}
    assert parts['R9'].x > parts['C1'].x


def test_the_operation_is_revision_checked_and_undoable(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        before = client.post('/api/state', json={}).json()
        rev = before['revision']
        assert client.post('/api/auto_layout', json={'revision': rev+1}).status_code == 409
        done = client.post('/api/auto_layout', json={'revision': rev})
        assert done.status_code == 200, done.text
        assert done.json()['circuit'] == arrange(Circuit.model_validate(before['circuit'])).model_dump()
        undone = client.post('/api/undo', json={'revision': done.json()['revision']})
        assert undone.json()['circuit'] == before['circuit']
