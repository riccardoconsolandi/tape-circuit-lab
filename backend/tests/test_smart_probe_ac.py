"""Independent checks of the simultaneous-node AC transfer solve.

The expected values below are closed-form voltage ratios, not values copied
from the implementation. All simulations require the real local ngspice.
"""
import copy
import hashlib
import math
import threading
import unittest
from unittest.mock import patch

from app.core import Part
from app.demos import demo
from app.smart_probe_ac import simulate_ac_transfer


FC = 1 / (2 * math.pi * 10000 * 1e-7)
COLUMNS = ['frequency_hz', 'input_real_v', 'input_imag_v',
           'output_real_v', 'output_imag_v', 'gain', 'gain_db', 'phase_deg']


def sweep():
    return dict(scale='linear', start=FC / 2, stop=FC * 1.5,
                points=3, source='V1')


class SimultaneousAcTransferTests(unittest.TestCase):
    def test_rc_closed_form_and_provenance(self):
        circuit = demo('rc')
        options = sweep()
        original = circuit.model_dump()
        saved_options = copy.deepcopy(options)
        result = simulate_ac_transfer(circuit, 'vin', 'out', options)
        self.assertEqual('ac_transfer', result['mode'])
        self.assertEqual(('vin', 'out'), (result['input_node'], result['output_node']))
        self.assertEqual(COLUMNS, result['columns'])
        self.assertEqual(3, len(result['rows']))
        row = result['rows'][1]
        expected = [FC, 1, 0, .5, -.5, 1 / math.sqrt(2),
                    20 * math.log10(1 / math.sqrt(2)), -45]
        for actual, value in zip(row, expected, strict=True):
            self.assertAlmostEqual(value, actual, delta=max(abs(value) * 2e-6, 1e-10))
        self.assertEqual(hashlib.sha256(result['netlist'].encode()).hexdigest(), result['sha256'])
        self.assertEqual(original, circuit.model_dump())
        self.assertEqual(saved_options, options)

    def test_nonideal_source_measures_input_not_assumes_one_volt(self):
        circuit = demo('rc')
        next(p for p in circuit.parts if p.id == 'V1').a = 'source'
        circuit.parts.append(Part(id='R2', a='source', b='vin', value=1000))
        row = simulate_ac_transfer(circuit, 'vin', 'out', sweep())['rows'][1]
        vin = complex(row[1], row[2])
        vout = complex(row[3], row[4])
        self.assertGreater(abs(vin - 1), .01)
        self.assertAlmostEqual(abs(vout / vin), 1 / math.sqrt(2), delta=2e-6)
        self.assertAlmostEqual(row[5], 1 / math.sqrt(2), delta=2e-6)
        self.assertAlmostEqual(abs(vout), 1 / math.sqrt(1 + 1.1**2), delta=2e-6)

    def test_same_node_unity(self):
        result = simulate_ac_transfer(demo('rc'), 'out', 'out', sweep())
        for row in result['rows']:
            self.assertAlmostEqual(row[5], 1, delta=1e-10)
            self.assertAlmostEqual(row[6], 0, delta=1e-10)
            self.assertAlmostEqual(row[7], 0, delta=1e-10)

    def test_zero_input_metrics_are_unavailable(self):
        circuit = demo('rc')
        circuit.parts.append(Part(id='V2', a='quiet', b='0', value=1))
        options = sweep()
        options['source'] = 'V2'
        for row in simulate_ac_transfer(circuit, 'vin', 'out', options)['rows']:
            self.assertEqual([None, None, None], row[5:8])

    def test_invalid_nodes_and_cancellation(self):
        for node in ['missing', 'vin)\nquit\n*', '', '0']:
            with self.subTest(node=node), self.assertRaises(ValueError):
                simulate_ac_transfer(demo('rc'), node, 'out', sweep())
        cancel = threading.Event()
        cancel.set()
        with self.assertRaises(ValueError):
            simulate_ac_transfer(demo('rc'), 'vin', 'out', sweep(), cancel=cancel)

    def test_log_sweep_missing_start_is_rejected(self):
        rows = [[10.0, 1, 0, 1, 0], [100.0, 1, 0, 1, 0]]
        with patch('app.smart_probe_ac.spice.run_deck', return_value=(rows, '')):
            with self.assertRaises(ValueError):
                simulate_ac_transfer(demo('rc'), 'vin', 'out',
                                     dict(start=1, stop=100, points_per_decade=10))


if __name__ == '__main__':
    unittest.main()
