"""Connectivity-only recognition of common circuit blocks."""

from .smart_probe_topology import _check_nodes, _parse_parts

__all__ = ["recognize_block"]

from .ics import LAYOUTS


def _result(status, kind, witnesses):
    return {"status": status, "kind": kind, "witnesses": list(witnesses)}


def _unrecognized():
    return _result("unrecognized", None, [])


def _ambiguous():
    return _result("ambiguous", None, [])


def _candidate(kind, witnesses):
    return _result("candidate", kind, witnesses)


def _amplifiers(circuit):
    """Split each dual op-amp into its two amplifiers and its supply pins.

    Pin roles are those of ``models.dual_opamp``. The parts of one device keep
    its id in front of a ``#``, which no component id contains.
    """
    for pid, t in circuit:
        # The number of terminals tells the package: a single has its spare pins too.
        found = {14: LAYOUTS[4], 8: LAYOUTS[2]}.get(len(t)) if pid[0] == "A" else None
        if found is None:
            yield pid, t
            continue
        keys = "abcdefghijklmn"
        for n, (out, minus, plus) in enumerate(found["stages"], 1):
            yield f"U{pid}#{n}", {"a": t[keys[plus]], "b": t[keys[minus]], "c": t[keys[out]]}
        yield f"{pid}#supply", {"a": t[keys[found["low"]]], "b": t[keys[found["high"]]]}


def _touching(circuit, node):
    return [(pid, t) for pid, t in circuit if node in t.values()]


def _two_terminal(pid, t, n1, n2):
    return len(t) == 2 and set(t.values()) == {n1, n2}


def _match_rc_lowpass(circuit, inp, out, ref):
    touching = _touching(circuit, out)
    r = [pid for pid, t in touching if pid[0] == "R" and _two_terminal(pid, t, inp, out)]
    c = [pid for pid, t in touching if pid[0] == "C" and _two_terminal(pid, t, out, ref)]
    if len(r) == 1 and len(c) == 1 and len(touching) == 2:
        return [r[0], c[0]]
    return None


def _match_rc_highpass(circuit, inp, out, ref):
    touching = _touching(circuit, out)
    c = [pid for pid, t in touching if pid[0] == "C" and _two_terminal(pid, t, inp, out)]
    r = [pid for pid, t in touching if pid[0] == "R" and _two_terminal(pid, t, out, ref)]
    if len(c) == 1 and len(r) == 1 and len(touching) == 2:
        return [c[0], r[0]]
    return None


def _match_voltage_divider(circuit, inp, out, ref):
    touching = _touching(circuit, out)
    r1 = [pid for pid, t in touching if pid[0] == "R" and _two_terminal(pid, t, inp, out)]
    r2 = [pid for pid, t in touching if pid[0] == "R" and _two_terminal(pid, t, out, ref)]
    if len(r1) == 1 and len(r2) == 1 and len(touching) == 2:
        return [r1[0], r2[0]]
    return None


def _match_diode_clipper(circuit, inp, out, ref):
    touching = _touching(circuit, out)
    r = [pid for pid, t in touching if pid[0] == "R" and _two_terminal(pid, t, inp, out)]
    if len(r) != 1:
        return None
    diodes = [(pid, t) for pid, t in touching
              if pid[0] == "D" and _two_terminal(pid, t, out, ref)]
    d_up = [pid for pid, t in diodes if t["a"] == out]
    d_down = [pid for pid, t in diodes if t["a"] == ref]
    if len(d_up) == 1 and len(d_down) == 1 and len(touching) == 3:
        return [r[0], d_up[0], d_down[0]]
    return None


def _is_load(pid, t, out, ref):
    return pid[0] in "RC" and _two_terminal(pid, t, out, ref)


def _match_buffer(circuit, inp, out, ref):
    touching = _touching(circuit, out)
    for pid, t in touching:
        if pid[0] == "U" and t.get("a") == inp and t.get("b") == out and t.get("c") == out:
            # A passive load does not open the feedback loop.
            if all(p == pid or _is_load(p, tt, out, ref) for p, tt in touching):
                return [pid]
    return None


def _match_inverting_amplifier(circuit, inp, out, ref):
    touching = _touching(circuit, out)
    for pid, t in touching:
        if pid[0] != "U":
            continue
        if t.get("a") != ref or t.get("c") != out:
            continue
        n = t.get("b")
        if n is None or n in (inp, out, ref):
            continue
        n_touching = _touching(circuit, n)
        if len(n_touching) != 3:
            continue
        r_in = [p for p, tt in n_touching if p[0] == "R" and _two_terminal(p, tt, inp, n)]
        r_out = [p for p, tt in n_touching if p[0] == "R" and _two_terminal(p, tt, n, out)]
        if len(r_in) == 1 and len(r_out) == 1:
            return [pid, r_in[0], r_out[0]]
    return None


def _match_noninverting_amplifier(circuit, inp, out, ref):
    touching = _touching(circuit, out)
    for pid, t in touching:
        if pid[0] != "U":
            continue
        if t.get("a") != inp or t.get("c") != out:
            continue
        n = t.get("b")
        if n is None or n in (inp, out, ref):
            continue
        n_touching = _touching(circuit, n)
        if len(n_touching) != 3:
            continue
        r_out = [p for p, tt in n_touching if p[0] == "R" and _two_terminal(p, tt, n, out)]
        r_ref = [p for p, tt in n_touching if p[0] == "R" and _two_terminal(p, tt, n, ref)]
        if len(r_out) == 1 and len(r_ref) == 1:
            return [pid, r_out[0], r_ref[0]]
    return None


def _bases(circuit, inp, ref):
    """Transistor inputs driven by ``inp``: directly or through one capacitor."""
    bases = {inp: []}
    for pid, t in circuit:
        if pid[0] == "C" and len(t) == 2 and inp in t.values():
            node = t["b"] if t["a"] == inp else t["a"]
            if node not in (inp, ref):
                bases[node] = [pid]
    return bases


def _match_common_emitter(circuit, inp, out, ref):
    touching = _touching(circuit, out)
    bases = _bases(circuit, inp, ref)
    for pid, t in touching:
        if pid[0] != "Q":
            continue
        base, e = t.get("b"), t.get("c")
        if t.get("a") != out or base not in bases or base in (out, ref):
            continue
        if e is None or e in (inp, out, base):
            continue
        # The emitter must return to the reference: otherwise the signal may
        # enter there, as in a common-base stage.
        if e != ref and not any(p[0] in "RP" and {e, ref} <= set(tt.values())
                                for p, tt in circuit):
            continue
        r = [p for p, tt in touching
             if p[0] == "R" and len(set(tt.values())) == 2
             and not {inp, base, ref} & set(tt.values())]
        if len(r) == 1 and len(touching) == 2:
            return [*bases[base], pid, r[0]]
    return None


def _match_emitter_follower(circuit, inp, out, ref):
    touching = _touching(circuit, out)
    bases = _bases(circuit, inp, ref)
    for pid, t in touching:
        if pid[0] != "Q":
            continue
        base = t.get("b")
        if base not in bases or base in (out, ref) or t.get("c") != out:
            continue
        a = t.get("a")
        if a is None or a in (inp, out, ref, base):
            continue
        r = [p for p, tt in touching if p[0] == "R" and _two_terminal(p, tt, out, ref)]
        if len(r) == 1 and len(touching) == 2:
            return [*bases[base], pid, r[0]]
    return None


def _match_feedback_pair(circuit, inp, out, ref):
    """Two direct-coupled stages with a resistor from the second emitter back
    to the first base, the topology of many two-transistor fuzz circuits."""
    supplies = {n for pid, t in circuit if pid[0] == "V" and ref in t.values()
                for n in t.values() if n != ref}
    transistors = [(pid, t) for pid, t in circuit
                   if pid[0] == "Q" and {"a", "b", "c"} <= set(t)]
    found = []
    for q1, t1 in transistors:
        base, link = t1["b"], t1["a"]
        bases = _bases(circuit, inp, ref)
        if base not in bases or t1["c"] != ref or link in supplies:
            continue
        for q2, t2 in transistors:
            if q2 == q1 or t2["b"] != link or t2["c"] in (ref, link, base):
                continue
            loads = [p for p, t in circuit
                     if p[0] == "R" and link in t.values() and supplies & set(t.values())]
            feedback = [p for p, t in circuit
                        if p[0] == "R" and _two_terminal(p, t, t2["c"], base)]
            if len(loads) != 1 or len(feedback) != 1:
                continue
            # Output: the second collector, or a point reached from it through
            # passive parts without crossing a supply or the reference.
            blocked = {ref, inp, base, link, t2["c"], *supplies}
            reached, todo = set(), [t2["a"]]
            while todo:
                node = todo.pop()
                if node in reached or node in blocked:
                    continue
                reached.add(node)
                todo += [n for p, t in circuit if p[0] in "RCP" and node in t.values()
                         for n in t.values()]
            if out in reached:
                found.append([*bases[base], q1, q2, feedback[0]])
    return found[0] if len(found) == 1 else None


_MATCHERS = {
    "rc_lowpass": _match_rc_lowpass,
    "rc_highpass": _match_rc_highpass,
    "voltage_divider": _match_voltage_divider,
    "diode_clipper": _match_diode_clipper,
    "buffer": _match_buffer,
    "inverting_amplifier": _match_inverting_amplifier,
    "noninverting_amplifier": _match_noninverting_amplifier,
    "common_emitter": _match_common_emitter,
    "emitter_follower": _match_emitter_follower,
    "feedback_pair": _match_feedback_pair,
}

_SIMPLE_KINDS = ("rc_lowpass", "rc_highpass", "voltage_divider")


def _has_partial_pair(touching, inp, out, ref):
    """Check if touching output contains a complete pair of a simple matcher."""
    for kind in _SIMPLE_KINDS:
        if kind == "rc_lowpass":
            r = [pid for pid, t in touching if pid[0] == "R" and _two_terminal(pid, t, inp, out)]
            c = [pid for pid, t in touching if pid[0] == "C" and _two_terminal(pid, t, out, ref)]
        elif kind == "rc_highpass":
            c = [pid for pid, t in touching if pid[0] == "C" and _two_terminal(pid, t, inp, out)]
            r = [pid for pid, t in touching if pid[0] == "R" and _two_terminal(pid, t, out, ref)]
        else:
            r1 = [pid for pid, t in touching if pid[0] == "R" and _two_terminal(pid, t, inp, out)]
            r2 = [pid for pid, t in touching if pid[0] == "R" and _two_terminal(pid, t, out, ref)]
            if len(r1) >= 1 and len(r2) >= 1:
                return True
            continue
        if len(r) >= 1 and len(c) >= 1:
            return True
    return False


def recognize_block(parts, input_node, output_node, reference_node):
    """Recognize a circuit block by connectivity only."""
    _check_nodes(input_node, output_node, reference_node)
    circuit = list(_amplifiers(_parse_parts(parts)))

    successes = []
    for kind, matcher in _MATCHERS.items():
        result = matcher(circuit, input_node, output_node, reference_node)
        if result is not None:
            successes.append((kind, result))

    if len(successes) == 1:
        kind, witnesses = successes[0]
        return _candidate(kind, [w.split("#")[0].removeprefix("U") if "#" in w else w
                                 for w in witnesses])

    if len(successes) > 1:
        return _ambiguous()

    # No matcher succeeded — check for ambiguous partial pairs on output.
    touching = _touching(circuit, output_node)
    if _has_partial_pair(touching, input_node, output_node, reference_node):
        return _ambiguous()

    return _unrecognized()
