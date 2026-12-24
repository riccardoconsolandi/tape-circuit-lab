"""Contract checks for an ARB catalog parity gate, not full UI coverage."""
import importlib.util
import json
import pathlib
import unittest

path = pathlib.Path(__file__).resolve().parents[2] / 'scripts' / 'check_arb_parity.py'
spec = importlib.util.spec_from_file_location('check_arb_parity', path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


def catalog(text='Hello {name}', kind='String'):
    return {'hello': text, '@hello': {'description': 'Greeting',
            'placeholders': {'name': {'type': kind}}}, '@@locale': 'en'}


class CatalogParityTests(unittest.TestCase):
    def test_project_catalogs(self):
        root = path.parents[1] / 'frontend' / 'lib' / 'l10n'
        en, it = (json.loads((root / ('app_' + lang + '.arb')).read_text())
                  for lang in ('en', 'it'))
        self.assertEqual([], module.check_catalogs(en, it))

    def test_equal_keys_and_types_are_accepted_despite_different_descriptions(self):
        en, it = catalog(), catalog('Ciao {name}')
        it['@@locale'] = 'it'
        it['@hello']['description'] = 'Saluto'
        self.assertEqual([], module.check_catalogs(en, it))

    def test_missing_and_empty_messages_are_rejected(self):
        for en, it in [({'hello': 'Hello'}, {}), ({}, {'hello': 'Ciao'}),
                       ({'hello': 'Hello'}, {'hello': '  '}),
                       ({'hello': 'Hello'}, {'hello': 42})]:
            with self.subTest(en=en, it=it):
                self.assertTrue(module.check_catalogs(en, it))

    def test_declared_placeholder_names_and_types_must_match(self):
        for other in [
            {'hello': 'Ciao', '@hello': {'placeholders': {}}},
            {'hello': 'Ciao {nome}', '@hello': {'placeholders': {'nome': {'type': 'String'}}}},
            catalog('Ciao {name}', 'int'),
            {'hello': 'Ciao {name}', '@hello': {'placeholders': 'invalid'}},
        ]:
            with self.subTest(other=other):
                self.assertTrue(module.check_catalogs(catalog(), other))

    def test_invalid_catalog_and_orphan_message_metadata_rejected(self):
        for en, it in [(None, {}), ({}, []), ({}, {}),
                       ({'hello': 'Hi', '@hello': None}, {'hello': 'Ciao'}),
                       ({'@ghost': {'placeholders': {}}}, {})]:
            with self.subTest(en=en, it=it):
                self.assertTrue(module.check_catalogs(en, it))

    def test_malformed_placeholder_specs_rejected_even_when_equal(self):
        for spec in (7, {'type': 42}, {'type': ''}):
            broken = {'hello': 'Hi {name}', '@hello': {'placeholders': {'name': spec}}}
            with self.subTest(spec=spec):
                self.assertTrue(module.check_catalogs(broken, broken))

    def test_global_arb_metadata_is_not_orphan_message_metadata(self):
        en, it = catalog(), catalog('Ciao {name}')
        en['@@last_modified'] = 'today'
        self.assertEqual([], module.check_catalogs(en, it))


if __name__ == '__main__':
    unittest.main()
