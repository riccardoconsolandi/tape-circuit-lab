"""Parts without an assumed pinout say what to choose, and a choice lets them route."""
import pytest
from app.demos import demo
from app.physical import execute

KINDS = ('breadboard', 'perfboard', 'stripboard')


@pytest.mark.parametrize('kind', KINDS)
@pytest.mark.parametrize('name,part,package', [
    ('pnp', 'Q1', 'onsemi-2n3906'),
    ('jfet', 'J1', 'interfet-j201'),
    ('mosfet', 'M1', 'fairchild-2n7000'),
])
def test_a_chosen_package_routes(kind, name, part, package):
    circuit = demo(name)
    with pytest.raises(ValueError, match=f'{part}: .*Choose a package for this part: .*{package}'):
        execute(circuit, None, f'generate_{kind}_layout', dict(kind=kind))
    board = execute(circuit, None, f'generate_{kind}_layout',
                    dict(kind=kind, packages={part: package}))
    assert board['validation']['valid']
    assert board['placements'][part]['package'] == package


def test_a_part_without_any_verified_package_says_so():
    with pytest.raises(ValueError, match='U1: .*can only be simulated'):
        execute(demo('opamp'), None, 'generate_breadboard_layout', dict(kind='breadboard'))
