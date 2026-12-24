import pytest
from pydantic import ValidationError

from app.core import Circuit, Part, lowpass
from app.spice import deck


def marked():
    circuit = lowpass().model_dump()
    circuit['parts'][1]['probes'] = 'b'
    circuit['annotations'] = [dict(x=40, y=60, text='Low-pass')]
    return Circuit(**circuit)


def test_marks_are_stored_and_never_reach_the_simulator():
    circuit = marked()
    assert circuit.parts[1].probes == 'b' and circuit.annotations[0].text == 'Low-pass'
    assert Circuit(**circuit.model_dump()) == circuit
    assert deck(circuit, 'op', 'out') == deck(lowpass(), 'op', 'out')


def test_older_projects_have_no_marks():
    old = lowpass().model_dump()
    del old['annotations']
    del old['parts'][0]['probes']
    assert Circuit(**old).annotations == []


@pytest.mark.parametrize('change', [
    dict(annotations=[dict(x=0, y=0, text='')]),
    dict(annotations=[dict(x=0, y=0, text='a'*201)]),
    dict(annotations=[dict(x=0, y=0, text='a')]*65),
    dict(annotations=[dict(x=0, y=0, text='a', colour='red')]),
])
def test_marks_are_bounded(change):
    with pytest.raises(ValidationError):
        Circuit(**{**lowpass().model_dump(), **change})


def test_a_test_point_names_terminals_only():
    with pytest.raises(ValidationError):
        Part(id='R1', a='in', b='0', value=1, probes='z')
