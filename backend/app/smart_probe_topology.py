"""Structural (topology-only) recognition of an RC low-pass section.

This module answers a single structural question about a validated,
circuit-like part list: does it contain exactly one resistor bridging
``input_node``/``output_node`` and exactly one capacitor bridging
``output_node``/``reference_node``, with nothing else touching
``output_node``?

It never evaluates anything physical or behavioural: no measured gain, no
cutoff frequency, no time-domain waveform, no operating region, no model
validity and no safety assessment.  Result mappings always carry exactly the
keys ``{"status", "kind", "witnesses"}``.
"""

from collections.abc import Iterable

__all__ = ["recognize_rc_lowpass"]

#: Node terminal keys accepted inside a component mapping.
_TERMINAL_KEYS = ("a", "b", "c", "d", "e", "f", "g", "h", "i")

#: The first character of a component id encodes its type.
_RESISTOR_TYPE = "R"
_CAPACITOR_TYPE = "C"

#: Statuses and kind label.
_UNRECOGNIZED = "unrecognized"
_AMBIGUOUS = "ambiguous"
_CANDIDATE = "candidate"
_RC_LOWPASS = "rc_lowpass"


def _result(status, kind, witnesses):
    """Build a fresh result mapping (never shared between calls)."""
    return {"status": status, "kind": kind, "witnesses": list(witnesses)}


def _unrecognized():
    return _result(_UNRECOGNIZED, None, [])


def _ambiguous():
    return _result(_AMBIGUOUS, None, [])


def _candidate(resistor_id, capacitor_id):
    return _result(_CANDIDATE, _RC_LOWPASS, [resistor_id, capacitor_id])


def _check_nodes(input_node, output_node, reference_node):
    """Validate that the three boundaries are distinct nonempty strings."""
    nodes = (input_node, output_node, reference_node)
    for position, name in enumerate(nodes):
        if not isinstance(name, str) or not name:
            raise ValueError(
                "boundary at position %d must be a nonempty string, got %r"
                % (position, name)
            )
    if len(set(nodes)) != 3:
        raise ValueError("input, output and reference nodes must be distinct")


def _parse_parts(parts):
    """Return ``(id, {terminal: node})`` pairs without mutating the input."""
    if isinstance(parts, (str, bytes, bytearray)) or not isinstance(parts, Iterable):
        raise ValueError("parts must be an iterable of component mappings")

    parsed = []
    seen = set()
    for index, part in enumerate(parts):
        if not isinstance(part, dict):
            raise ValueError("part at index %d is not a mapping" % index)

        part_id = part.get("id")
        if (not isinstance(part_id, str) or not part_id
                or not (part_id[0].isascii() and part_id[0].isalpha())):
            raise ValueError(
                "part at index %d has an invalid component id %r" % (index, part_id)
            )
        if part_id in seen:
            raise ValueError("duplicate component id %r" % part_id)
        seen.add(part_id)

        terminals = {}
        for key in _TERMINAL_KEYS:
            if key not in part:
                continue
            value = part[key]
            if value is None and key not in ("a", "b"):
                continue
            if not isinstance(value, str) or not value:
                raise ValueError(
                    "part %r has invalid terminal %r: %r" % (part_id, key, value)
                )
            terminals[key] = value

        if "a" not in terminals or "b" not in terminals:
            raise ValueError("part %r is missing a required terminal" % part_id)

        parsed.append((part_id, terminals))
    return parsed


def recognize_rc_lowpass(parts, input_node, output_node, reference_node):
    """Recognize a first-order RC low-pass topology by connectivity only.

    Returns a mapping with exactly the keys ``status``, ``kind`` and
    ``witnesses``.  ``status`` is one of ``candidate``, ``ambiguous`` or
    ``unrecognized``; ``kind`` is ``"rc_lowpass"`` only for ``candidate``.
    """
    _check_nodes(input_node, output_node, reference_node)
    circuit = _parse_parts(parts)

    resistor_witnesses = []
    capacitor_witnesses = []
    other_touches_output = False

    for part_id, terminals in circuit:
        component_type = part_id[0]
        attached = set(terminals.values())
        touches_output = output_node in attached

        if (len(terminals) == 2 and component_type == _RESISTOR_TYPE
                and attached == {input_node, output_node}):
            resistor_witnesses.append(part_id)
        elif (len(terminals) == 2 and component_type == _CAPACITOR_TYPE
                and attached == {output_node, reference_node}):
            capacitor_witnesses.append(part_id)
        else:
            # Not a witness: opaque subcircuit, other type, extra pins,
            # different net names, or unrelated placement elsewhere.
            if touches_output:
                other_touches_output = True

    if not resistor_witnesses or not capacitor_witnesses:
        # No complete matching pair at all: nothing to disambiguate.
        return _unrecognized()

    if (len(resistor_witnesses) != 1 or len(capacitor_witnesses) != 1
            or other_touches_output):
        # Multiple matching choices, or something else on the output node.
        return _ambiguous()

    return _candidate(resistor_witnesses[0], capacitor_witnesses[0])
