"""The generated OpenAPI file matches the operations and models of the service."""
import importlib.util
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('openapi_script', ROOT/'scripts/openapi.py')
openapi = importlib.util.module_from_spec(spec)
spec.loader.exec_module(openapi)


def test_the_file_is_current():
    assert openapi.TARGET.read_text(encoding='utf-8') == openapi.rendered(), \
        'run: python scripts/openapi.py'


def test_every_operation_is_described_and_reachable():
    from app.access import READ_OPS, WRITE_OPS
    from app.workbench import TOOLS
    names = set(openapi.operations())
    assert READ_OPS | WRITE_OPS <= names and set(TOOLS) <= names
    # A new fixed operation needs its fields; physical commands share one entry.
    described = set(openapi.FIELDS) | set(openapi.agent_operations())
    assert names - set(TOOLS) == described - set(TOOLS)
    assert not set(openapi.FIELDS) & set(openapi.agent_operations())
    document = json.loads(openapi.TARGET.read_text(encoding='utf-8'))
    assert set(document['paths']) == {f'/api/v1/{name}' for name in names}
    refs = re.findall(r'"#/components/schemas/(\w+)"', json.dumps(document))
    assert set(refs) <= set(document['components']['schemas'])
    value = document['paths']['/api/v1/value']['post']['requestBody']
    assert value['content']['application/json']['schema']['required'] == ['revision', 'id', 'value']


def test_no_credential_is_written():
    text = openapi.TARGET.read_text(encoding='utf-8')
    assert not re.search(r'Bearer [A-Za-z0-9_-]{8,}|\b[0-9a-f]{32,}\b', text)
