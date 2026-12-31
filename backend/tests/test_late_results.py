"""Work that ends late, or never, must not spoil a project or a board."""
import pytest

from app import spice
from app.physical import ratings
from test_physical_ratings import divider, validate
from app.physical import execute


def test_a_slow_rating_check_gives_up_and_says_so(monkeypatch):
    circuit = divider()
    board = execute(circuit, {}, 'generate_perfboard_layout', {})
    circuit.parts[1].volts = 7

    def stuck(c, mode, probe, options, cancel):
        assert cancel.wait(5)
        raise ValueError('Simulation cancelled')

    monkeypatch.setattr(spice, 'simulate', stuck)
    monkeypatch.setattr(ratings, 'SCREEN_SECONDS', .05)
    ratings._screen.cache_clear()
    try:
        report = validate(circuit, board)
    finally:
        ratings._screen.cache_clear()
    assert ratings.TOO_SLOW in report['warnings']
    assert report['rating_screen']['status'] == 'not-rated'


def test_a_slow_current_measurement_still_chooses_packages_from_the_voltages(monkeypatch):
    from app import analysis
    from app.physical import selection

    def stuck(c, mode, probe, options, cancel):
        assert cancel.wait(5)
        raise ValueError('Simulation cancelled')

    monkeypatch.setattr(analysis, 'measure', stuck)
    monkeypatch.setattr(selection, 'CURRENT_SECONDS', .05)
    selection._needs.cache_clear()
    try:
        needs = selection.needs(divider())
    finally:
        selection._needs.cache_clear()
    assert needs['R1']['voltage_V'] > 0 and needs['R1']['power_W'] == 0
