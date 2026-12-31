"""Panel arrangement survives a restart, rejects bad data and never touches the project."""
import pytest
from app import probe_layout

PANEL = dict(component='R1', terminal='b', x=40.0, y=300.0, width=300.0, height=200.0, time=True)


def test_roundtrip(tmp_path):
    assert probe_layout.read(tmp_path) == []
    probe_layout.write(tmp_path, [PANEL])
    assert probe_layout.read(tmp_path) == [PANEL]


@pytest.mark.parametrize('bad', [
    None, 'x', [PANEL]*7, [dict(PANEL, component='../x')], [dict(PANEL, terminal='z')],
    [dict(PANEL, width=1)], [dict(PANEL, x=float('nan'))], [dict(PANEL, extra=1)],
])
def test_invalid_layout_is_rejected_and_keeps_the_saved_one(tmp_path, bad):
    probe_layout.write(tmp_path, [PANEL])
    with pytest.raises(ValueError):
        probe_layout.write(tmp_path, bad)
    assert probe_layout.read(tmp_path) == [PANEL]


def test_damaged_file_is_ignored(tmp_path):
    (tmp_path / probe_layout.NAME).write_text('{not json')
    assert probe_layout.read(tmp_path) == []


def test_a_reference_node_is_kept(tmp_path):
    chosen = dict(PANEL, reference='base')
    probe_layout.write(tmp_path, [chosen])
    assert probe_layout.read(tmp_path) == [chosen]
