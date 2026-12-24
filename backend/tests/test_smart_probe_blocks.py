import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from app.smart_probe_blocks import recognize_block  # noqa: E402


def part(pid, a, b, c=None):
    return {"id": pid, "a": a, "b": b, "c": c}


def run(parts, inp="in", out="out", ref="0"):
    return recognize_block(parts, inp, out, ref)


class Blocks(unittest.TestCase):
    def found(self, result, kind, witnesses):
        self.assertEqual({"status", "kind", "witnesses"}, set(result))
        self.assertEqual(("candidate", kind), (result["status"], result["kind"]))
        self.assertEqual(sorted(witnesses), sorted(result["witnesses"]))

    def nothing(self, result, status="unrecognized"):
        self.assertEqual({"status": status, "kind": None, "witnesses": []}, result)

    def test_rc_lowpass_and_highpass(self):
        self.found(run([part("R1", "in", "out"), part("C1", "out", "0")]), "rc_lowpass", ["R1", "C1"])
        self.found(run([part("C1", "out", "in"), part("R1", "0", "out")]), "rc_highpass", ["C1", "R1"])

    def test_voltage_divider_ignores_the_source_on_the_input(self):
        parts = [part("V1", "in", "0"), part("R1", "in", "out"), part("R2", "out", "0")]
        self.found(run(parts), "voltage_divider", ["R1", "R2"])

    def test_extra_branch_on_output_is_not_a_candidate(self):
        parts = [part("R1", "in", "out"), part("R2", "out", "0"), part("C1", "out", "0")]
        self.nothing(run(parts), "ambiguous")

    def test_diode_clipper_needs_opposite_diodes(self):
        base = [part("R1", "in", "out"), part("D1", "out", "0")]
        self.found(run(base + [part("D2", "0", "out")]), "diode_clipper", ["R1", "D1", "D2"])
        self.nothing(run(base + [part("D2", "out", "0")]))
        self.nothing(run(base))

    def test_inverting_amplifier(self):
        parts = [part("U1", "0", "n", "out"), part("R1", "in", "n"), part("R2", "n", "out")]
        self.found(run(parts), "inverting_amplifier", ["U1", "R1", "R2"])
        self.found(run(parts + [part("R9", "out", "0")]), "inverting_amplifier", ["U1", "R1", "R2"])
        self.nothing(run(parts + [part("C1", "n", "out")]))

    def test_noninverting_amplifier_and_buffer(self):
        parts = [part("U1", "in", "n", "out"), part("R1", "n", "0"), part("R2", "out", "n")]
        self.found(run(parts), "noninverting_amplifier", ["U1", "R1", "R2"])
        self.found(run([part("U1", "in", "out", "out")]), "buffer", ["U1"])
        self.nothing(run([part("U1", "out", "in", "out")]))

    def test_common_emitter_and_follower(self):
        # Q terminals: a collector, b base, c emitter.
        stage = [part("Q1", "out", "in", "e"), part("R1", "vcc", "out"), part("R2", "e", "0")]
        self.found(run(stage), "common_emitter", ["Q1", "R1"])
        follower = [part("Q1", "vcc", "in", "out"), part("R1", "out", "0")]
        self.found(run(follower), "emitter_follower", ["Q1", "R1"])
        self.nothing(run([part("Q1", "out", "in", "0"), part("R1", "in", "out")]))

    def test_input_capacitor_leads_to_the_base(self):
        stage = [part("C1", "in", "b"), part("R3", "vcc", "b"), part("R4", "b", "0"),
                 part("Q1", "out", "b", "e"), part("R1", "vcc", "out"), part("R2", "e", "0")]
        self.found(run(stage), "common_emitter", ["C1", "Q1", "R1"])
        follower = [part("C1", "b", "in"), part("Q1", "vcc", "b", "out"), part("R1", "out", "0")]
        self.found(run(follower), "emitter_follower", ["C1", "Q1", "R1"])

    def test_common_base_is_not_a_common_emitter(self):
        parts = [part("V2", "b", "0"), part("R1", "vcc", "out"),
                 part("Q1", "out", "b", "e"), part("R2", "e", "in")]
        self.nothing(run(parts, inp="b"))
        self.nothing(run(parts))

    def test_buffer_keeps_its_loop_with_a_passive_load(self):
        buffer = [part("U1", "in", "out", "out")]
        self.found(run(buffer + [part("R4", "out", "0")]), "buffer", ["U1"])
        self.nothing(run(buffer + [part("R4", "out", "x")]))

    def test_feedback_pair_needs_the_whole_loop(self):
        pair = {
            "supply": part("V2", "vcc", "0"), "input": part("C1", "b", "in"),
            "q1": part("Q1", "link", "b", "0"), "load": part("R1", "vcc", "link"),
            "q2": part("Q2", "col", "link", "e"), "feedback": part("R2", "e", "b"),
            "emitter": part("R5", "e", "0"), "collector": part("R3", "vcc", "col"),
            "output": part("C3", "col", "out")}
        self.found(run(list(pair.values())), "feedback_pair", ["C1", "Q1", "Q2", "R2"])
        for missing in ("feedback", "load", "q1", "q2", "output"):
            self.nothing(run([p for k, p in pair.items() if k != missing]))

    @staticmethod
    def dual(pid, *pins):
        """OUT1, -IN1, +IN1, V-, +IN2, -IN2, OUT2, V+, as in the DIP-8."""
        return {"id": pid, **dict(zip("abcdefgh", pins, strict=True))}

    def test_each_half_of_a_dual_op_amp_is_recognized(self):
        # First half: non-inverting. Second half: buffer driven by the first.
        chip = self.dual("A1", "mid", "fb", "in", "vee", "mid", "out", "out", "vcc")
        parts = [chip, part("R1", "fb", "0"), part("R2", "mid", "fb"), part("R3", "out", "0")]
        self.found(run(parts, out="mid"), "noninverting_amplifier", ["A1", "R1", "R2"])
        self.found(run(parts, inp="mid"), "buffer", ["A1"])
        # Across both halves there is no single block.
        self.nothing(run(parts))

    def test_dual_op_amp_inverting_half_and_wrong_inputs(self):
        def circuit(minus, plus):
            return [self.dual("A1", "out", minus, plus, "vee", "0", "z", "z", "vcc"),
                    part("R1", "in", "n"), part("R2", "n", "out")]
        self.found(run(circuit("n", "0")), "inverting_amplifier", ["A1", "R1", "R2"])
        self.nothing(run(circuit("0", "n")))  # positive feedback

    def test_dual_op_amp_output_on_a_supply_is_not_a_buffer(self):
        self.nothing(run([self.dual("A1", "out", "out", "in", "vee", "0", "z", "z", "out")]))

    def test_dual_op_amp_model_agrees_with_the_pin_roles(self):
        from app.core import Circuit
        from app.smart_probe_ac import simulate_ac_transfer
        parts = [dict(self.dual("A1", "mid", "fb", "vin", "vee", "mid", "out", "out", "vcc"),
                      value=1e5),
                 dict(part("R1", "fb", "0"), value=1e4), dict(part("R2", "mid", "fb"), value=3e4),
                 dict(part("R3", "out", "0"), value=1e5), dict(part("V1", "vin", "0"), value=1),
                 dict(part("V2", "vcc", "0"), value=9), dict(part("V3", "0", "vee"), value=9)]
        circuit = Circuit(parts=parts)
        reply = simulate_ac_transfer(circuit, "vin", "mid")
        self.assertEqual("noninverting_amplifier", reply["topology"]["kind"])
        self.assertAlmostEqual(1 + 3e4 / 1e4, reply["rows"][0][5], delta=0.001)

    def test_bundled_examples(self):
        from app.demos import demo
        for name, kind in {
            "rc": "rc_lowpass", "divider": "voltage_divider", "highpass": "rc_highpass",
            "clip": "diode_clipper", "bjt": "common_emitter", "fuzz": "common_emitter",
            "opamp": "inverting_amplifier", "noninverting": "noninverting_amplifier",
            "buffer": "buffer", "feedback_fuzz": "feedback_pair", "common_base": None,
            "tone": None, "tube_screamer": None, "differential": None,
        }.items():
            parts = [p.model_dump() for p in demo(name).parts]
            self.assertEqual(kind, run(parts, inp="vin")["kind"], name)

    def test_names_and_order_are_not_evidence(self):
        parts = [part("C7", "y", "gnd"), part("R9", "y", "x")]
        self.found(recognize_block(parts, "x", "y", "gnd"), "rc_lowpass", ["R9", "C7"])

    def test_two_matching_blocks_are_ambiguous(self):
        parts = [part("R1", "in", "out"), part("R2", "in", "out"), part("C1", "out", "0")]
        self.nothing(run(parts), "ambiguous")

    def test_invalid_boundaries_and_parts_are_rejected(self):
        for bad in (("in", "in", "0"), ("", "out", "0"), ("in", "out", "out")):
            with self.assertRaises(ValueError):
                recognize_block([], *bad)
        with self.assertRaises(ValueError):
            run([part("R1", "in", "out"), part("R1", "out", "0")])

    def test_input_is_not_mutated_and_empty_is_unrecognized(self):
        parts = [part("R1", "in", "out"), part("C1", "out", "0")]
        before = [dict(p) for p in parts]
        run(parts)
        self.assertEqual(before, parts)
        self.nothing(run([]))


if __name__ == "__main__":
    unittest.main()
