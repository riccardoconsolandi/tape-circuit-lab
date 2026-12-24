import importlib.util
import math
import os
import unittest

_spec = importlib.util.spec_from_file_location(
    "smart_probe",
    os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "app", "smart_probe.py")),
)
sp = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sp)
transfer_samples = sp.transfer_samples

TOL = 1e-9


def _close(a, b):
    if a is None or b is None:
        assert a is b, f"expected {b!r}, got {a!r}"
    else:
        assert abs(a - b) < TOL, f"expected {b!r}, got {a!r}"


class TestTransferSamples(unittest.TestCase):
    def test_non_unit_complex_input(self):
        r = transfer_samples([1000.0], [2.0 + 1.0j], [3.0 + 4.0j])
        e = r[0]
        self.assertEqual(e["frequency_hz"], 1000.0)
        g = abs(3.0 + 4.0j) / abs(2.0 + 1.0j)
        _close(e["gain"], g)
        _close(e["gain_db"], 20.0 * math.log10(g))
        p = math.degrees(math.atan2(1.0, 2.0))
        while p > 180.0:
            p -= 360.0
        while p < -180.0:
            p += 360.0
        _close(e["phase_deg"], p)

    def test_inversion_phase(self):
        r = transfer_samples([500.0], [1.0 + 0.0j], [-1.0 + 0.0j])
        e = r[0]
        _close(e["gain"], 1.0)
        _close(e["gain_db"], 0.0)
        _close(e["phase_deg"], 180.0)

    def test_phase_shift(self):
        r = transfer_samples([700.0], [1.0 + 0.0j], [0.0 + 1.0j])
        e = r[0]
        _close(e["gain"], 1.0)
        _close(e["phase_deg"], 90.0)

    def test_negative_phase_shift(self):
        r = transfer_samples([800.0], [1.0 + 0.0j], [0.0 - 1.0j])
        e = r[0]
        _close(e["gain"], 1.0)
        _close(e["phase_deg"], -90.0)

    def test_phase_wrap_and_inputs_are_unchanged(self):
        frequencies = [1.0, 2.0]
        vin = [complex(-1, 1e-6), complex(-1, -1e-6)]
        vout = list(reversed(vin))
        before = (frequencies[:], vin[:], vout[:])
        rows = transfer_samples(frequencies, vin, vout)
        expected = math.degrees(2 * math.atan(1e-6))
        _close(rows[0]["phase_deg"], expected)
        _close(rows[1]["phase_deg"], -expected)
        self.assertEqual((frequencies, vin, vout), before)

    def test_large_finite_phasors_have_finite_relative_phase(self):
        result = transfer_samples([1.0], [complex(1e308, 1e308)],
                                  [complex(1e308, -1e308)])[0]
        _close(result["gain"], 1.0)
        _close(result["phase_deg"], -90.0)

    def test_nonzero_unrepresentable_ratio_is_rejected(self):
        with self.assertRaises(ValueError):
            transfer_samples([1.0], [complex(1e308, 0)], [complex(1e-300, 0)])

    def test_unrepresentable_magnitude_is_rejected_as_value_error(self):
        with self.assertRaises(ValueError):
            transfer_samples([1.0], [complex(1.7e308, 1.7e308)], [1+0j])
        with self.assertRaises(ValueError):
            transfer_samples([1.0], [complex(1.7e308, 1.7e308)], [0j])

    def test_unrepresentable_integer_arguments_raise_value_error(self):
        with self.assertRaises(ValueError):
            transfer_samples([10**1000], [1+0j], [1+0j])
        with self.assertRaises(ValueError):
            transfer_samples([1.0], [1+0j], [1+0j], min_input=10**1000)

    def test_zero_input_vin(self):
        r = transfer_samples([1000.0], [0.0 + 0.0j], [1.0 + 0.0j])
        e = r[0]
        _close(e["gain"], None)
        _close(e["gain_db"], None)
        _close(e["phase_deg"], None)

    def test_below_threshold(self):
        r = transfer_samples([1000.0], [1e-13 + 0.0j], [1.0 + 0.0j])
        e = r[0]
        _close(e["gain"], None)
        _close(e["gain_db"], None)
        _close(e["phase_deg"], None)

    def test_at_threshold(self):
        r = transfer_samples([1000.0], [1e-12 + 0.0j], [2e-12 + 0.0j])
        e = r[0]
        _close(e["gain"], None)
        _close(e["gain_db"], None)
        _close(e["phase_deg"], None)

    def test_custom_min_input(self):
        r = transfer_samples([1000.0, 2000.0], [1e-7 + 0.0j, 1e-5 + 0.0j],
                             [1.0 + 0.0j, 2.0 + 0.0j], min_input=1e-6)
        _close(r[0]["gain"], None)
        self.assertIsNotNone(r[1]["gain"])
        _close(r[1]["gain"], 200000.0)

    def test_zero_output(self):
        r = transfer_samples([1000.0], [1.0 + 0.0j], [0.0 + 0.0j])
        e = r[0]
        _close(e["gain"], 0.0)
        _close(e["gain_db"], None)
        _close(e["phase_deg"], None)

    def test_empty_lists(self):
        with self.assertRaises(ValueError):
            transfer_samples([], [], [])

    def test_mismatched_lengths(self):
        with self.assertRaises(ValueError):
            transfer_samples([1000.0], [1.0 + 0.0j], [1.0 + 0.0j, 2.0 + 0.0j])

    def test_nonfinite_values(self):
        with self.assertRaises(ValueError):
            transfer_samples([1000.0], [float("nan") + 0.0j], [1.0 + 0.0j])
        with self.assertRaises(ValueError):
            transfer_samples([1000.0], [1.0 + 0.0j], [float("inf") + 0.0j])

    def test_non_increasing_frequencies(self):
        with self.assertRaises(ValueError):
            transfer_samples([1000.0, 500.0], [1.0 + 0.0j, 1.0 + 0.0j],
                             [1.0 + 0.0j, 1.0 + 0.0j])

    def test_equal_adjacent_frequencies(self):
        with self.assertRaises(ValueError):
            transfer_samples([1000.0, 1000.0], [1.0 + 0.0j, 1.0 + 0.0j],
                             [1.0 + 0.0j, 1.0 + 0.0j])

    def test_frequencies_must_remain_distinct_after_float_conversion(self):
        with self.assertRaises(ValueError):
            transfer_samples([2**53, 2**53 + 1], [1+0j, 1+0j], [1+0j, 1+0j])

    def test_zero_frequency(self):
        with self.assertRaises(ValueError):
            transfer_samples([0.0], [1.0 + 0.0j], [1.0 + 0.0j])

    def test_negative_frequency(self):
        with self.assertRaises(ValueError):
            transfer_samples([-1000.0], [1.0 + 0.0j], [1.0 + 0.0j])

    def test_invalid_threshold(self):
        with self.assertRaises(ValueError):
            transfer_samples([1000.0], [1.0 + 0.0j], [1.0 + 0.0j], min_input=-1.0)
        with self.assertRaises(ValueError):
            transfer_samples([1000.0], [1.0 + 0.0j], [1.0 + 0.0j], min_input=float("nan"))
        with self.assertRaises(ValueError):
            transfer_samples([1000.0], [1.0 + 0.0j], [1.0 + 0.0j], min_input=0.0)
        with self.assertRaises(ValueError):
            transfer_samples([1000.0], [1.0 + 0.0j], [1.0 + 0.0j], min_input=float("inf"))


if __name__ == "__main__":
    unittest.main()
