"""Saving over a project and comparing stored revisions."""
import pytest
from app.demos import demo
from app.persistence import Store
from app.revisions import compare


def edited(circuit, **changes):
    data = circuit.model_dump()
    data['parts'][0].update(changes)
    return type(circuit).model_validate(data)


def test_a_saved_project_can_be_replaced_only_on_request(tmp_path):
    store = Store(tmp_path)
    rev, first = store.read()
    store.change(rev, 'save', dict(name='demo'), first)
    store.change(rev, 'save', dict(name='other'), first)
    second = demo('fuzz')
    with pytest.raises(ValueError, match='already used'):
        store.change(rev, 'save', dict(name='demo'), second)
    assert store.read('demo')[1] == first
    with pytest.raises(ValueError, match='boolean'):
        store.change(rev, 'save', dict(name='demo', overwrite='yes'), second)
    store.change(rev, 'save', dict(name='demo', overwrite=True), second)
    assert store.read('demo')[1] == second and store.read('other')[1] == first
    assert store.names() == ['demo', 'other']
    assert store.read() == (rev, first)
    assert Store(tmp_path).read('demo')[1] == second


def test_comparison_lists_every_kind_of_change():
    before = demo('divider')
    after = edited(before, value=before.parts[0].value*2, x=before.parts[0].x+40)
    after.parts.append(after.parts[1].model_copy(update=dict(id='R9')))
    after.notes = 'changed'
    name = before.parts[0].id
    d = compare(before, after)
    assert [p['id'] for p in d['added']] == ['R9'] and d['removed'] == []
    assert d['changed'] == [dict(id=name, fields=dict(value=[before.parts[0].value, before.parts[0].value*2]))]
    assert d['moved'] == [name] and d['sections'] == ['notes']
    back = compare(after, before)
    assert [p['id'] for p in back['removed']] == ['R9'] and back['added'] == []
    same = compare(before, before)
    assert not any(same.values())
