"""Exact transfer identities, plus agreement with real ngspice output."""
from threading import Event

import pytest
import sympy as sp

from app.demos import demo
from app.lab import analyze


s, R1, R2, C1, L1 = sp.symbols("s R1 R2 C1 L1")


@pytest.mark.parametrize("name,probe,expected", [
    ("rc", "out", 1/(1+s*R1*C1)),
    ("rc", "vin", 1),
    ("highpass", "out", s*R1*C1/(1+s*R1*C1)),
    ("divider", "out", R2/(R1+R2)),
    ("rl", "out", s*L1/(R1+s*L1)),
    ("rlc", "out", 1/(1+s*R1*C1+s**2*L1*C1)),
])
def test_symbolic(name, probe, expected):
    result = analyze(demo(name), "symbolic", probe)
    assert result["mode"] == "symbolic"
    assert sp.cancel(sp.sympify(result["expression"])-expected) == 0
    assert len(result["rows"]) == 1201
    # Well-conditioned teaching networks at the 13 sampled AC points.
    # This leaves room for phase round trips and decimal ngspice output.
    assert result["max_complex_error"] < 1e-10
    print(name, probe, result["expression"], result["max_complex_error"])


def test_symbolic_boundaries():
    with pytest.raises(ValueError, match="RLC"):
        analyze(demo("clip"), "symbolic", "out")
    stop = Event()
    stop.set()
    with pytest.raises(ValueError, match="cancelled"):
        analyze(demo("rc"), "symbolic", "out", cancel=stop)


def test_equation_in_time():
    text = analyze(demo("rc"), "symbolic", "out")["differential_equation"]
    assert text == "(C1*R1)*dvout/dt + vout(t) = vin(t)"
