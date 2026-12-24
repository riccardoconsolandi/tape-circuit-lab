import importlib.util
import pathlib
import unittest

_PATH = pathlib.Path(__file__).resolve().parents[1] / "app" / "smart_probe_topology.py"
_spec = importlib.util.spec_from_file_location("smart_probe_topology", _PATH)
mod = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(mod)
recognize = mod.recognize_rc_lowpass

KEYS = {"status", "kind", "witnesses"}


def part(pid, a, b):
    return {"id": pid, "a": a, "b": b}


def base():
    return [part("R1", "in", "out"), part("C1", "out", "ref")]


class RecognizeRCLowpassTests(unittest.TestCase):
    # Structural contract only: the recognizer must not expose gain, cutoff,
    # time-domain or any validated physical behaviour, so only these keys are
    # allowed in the result mapping.
    def assert_candidate(self, result, witnesses):
        self.assertEqual(KEYS, set(result))
        self.assertEqual("candidate", result["status"])
        self.assertEqual("rc_lowpass", result["kind"])
        self.assertEqual(sorted(witnesses), sorted(result["witnesses"]))

    def assert_not_candidate(self, result, status):
        self.assertEqual(KEYS, set(result))
        self.assertEqual(status, result["status"])
        self.assertIsNone(result["kind"])
        self.assertEqual([], result["witnesses"])

    def test_candidate(self):
        self.assert_candidate(recognize(base(), "in", "out", "ref"), ["R1", "C1"])

    def test_unrelated_component_elsewhere_is_allowed(self):
        parts = base() + [part("R2", "x", "y"), part("C2", "y", "z")]
        self.assert_candidate(recognize(parts, "in", "out", "ref"), ["R1", "C1"])

    def test_extra_component_touching_output_is_ambiguous(self):
        extras = [part("R2", "out", "load"), part("C2", "out", "ref2"),
                  part("C2", "load", "out"), part("V1", "out", "ref")]
        for extra in extras:
            with self.subTest(extra=extra):
                self.assert_not_candidate(recognize(base() + [extra], "in", "out", "ref"),
                                          "ambiguous")

    def test_extra_component_third_pin_on_output_is_ambiguous(self):
        parts = base() + [{"id": "Q1", "a": "rail", "b": "bias", "c": "out"}]
        self.assert_not_candidate(recognize(parts, "in", "out", "ref"), "ambiguous")

    def test_optional_null_pins_match_real_model_dump(self):
        parts = [{**p, **{k: None for k in "cdefghi"}} for p in base()]
        self.assert_candidate(recognize(parts, "in", "out", "ref"), ["R1", "C1"])

    def test_ninth_pin_is_checked(self):
        parts = base() + [{"id": "A1", "a": "rail", "b": "bias", "i": "out"}]
        self.assert_not_candidate(recognize(parts, "in", "out", "ref"), "ambiguous")

    def test_duplicate_component_ids_are_rejected(self):
        parts = base() + [part("R1", "x", "y")]
        with self.assertRaises(ValueError):
            recognize(parts, "in", "out", "ref")

    def test_multiple_resistor_choices_is_ambiguous(self):
        parts = base() + [part("R2", "in", "out")]
        self.assert_not_candidate(recognize(parts, "in", "out", "ref"), "ambiguous")

    def test_multiple_capacitor_choices_is_ambiguous(self):
        parts = base() + [part("C2", "out", "ref")]
        self.assert_not_candidate(recognize(parts, "in", "out", "ref"), "ambiguous")

    def test_reversed_endpoints_and_part_order_do_not_matter(self):
        flipped = [{"id": p["id"], "b": p["a"], "a": p["b"]} for p in reversed(base())]
        self.assert_candidate(recognize(flipped, "in", "out", "ref"), ["R1", "C1"])

    def test_renamed_ids_and_net_labels_do_not_matter(self):
        parts = [part("R9", "n_in", "n_out"), part("C7", "n_out", "n_gnd")]
        self.assert_candidate(recognize(parts, "n_in", "n_out", "n_gnd"), ["R9", "C7"])

    def test_swapped_resistor_and_capacitor_is_unrecognized(self):
        parts = [part("R1", "out", "ref"), part("C1", "in", "out")]
        self.assert_not_candidate(recognize(parts, "in", "out", "ref"), "unrecognized")

    def test_swapped_input_and_output_is_unrecognized(self):
        self.assert_not_candidate(recognize(base(), "out", "in", "ref"), "unrecognized")

    def test_capacitor_to_wrong_reference_is_unrecognized(self):
        parts = [part("R1", "in", "out"), part("C1", "out", "other")]
        self.assert_not_candidate(recognize(parts, "in", "out", "ref"), "unrecognized")

    def test_missing_part_is_unrecognized(self):
        for parts in ([part("R1", "in", "out")], [part("C1", "out", "ref")], []):
            with self.subTest(parts=parts):
                self.assert_not_candidate(recognize(parts, "in", "out", "ref"),
                                          "unrecognized")

    def test_unknown_only_circuit_is_unrecognized(self):
        parts = [part("U1", "in", "out"), part("X2", "out", "ref")]
        self.assert_not_candidate(recognize(parts, "in", "out", "ref"), "unrecognized")

    def test_invalid_boundaries_raise_value_error(self):
        bad = [("in", "in", "ref"), ("in", "out", "in"), ("in", "out", "out"),
               ("", "out", "ref"), ("in", "", "ref"), ("in", "out", "")]
        for args in bad:
            with self.subTest(args=args):
                with self.assertRaises(ValueError):
                    recognize(base(), *args)


if __name__ == "__main__":
    unittest.main()
