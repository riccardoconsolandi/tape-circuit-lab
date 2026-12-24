"""Every backend message the interface can show has an Italian wording."""
import ast
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TABLE = ROOT/'frontend/lib/design_system/backend_messages.dart'
# Answers to malformed API requests, which the interface never sends.
PROTOCOL = {
    'Expected JSON object', 'Expected options object', 'Expected list of archive results',
    'Expected status, enable or disable', 'Expected boolean remove_dc', 'Expected boolean overwrite', 'Expected integer target revision',
    'Expected translated phrases', 'Reports are translated by the editor',
    'Invalid session token', 'Unknown operation', 'Unknown board operation', 'Unknown manufacturing operation'}
# Numerical preconditions of the transfer function, checked before a job reports.
INTERNAL = {'smart_probe.py', 'smart_probe_topology.py'}


def wording(node):
    if isinstance(node, ast.Constant) and isinstance(node.value, str):
        return [node.value]
    if isinstance(node, ast.JoinedStr):
        return [''.join(v.value if isinstance(v, ast.Constant) else 'X1' for v in node.values)]
    if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Add):
        return [a+b for a in wording(node.left) or ['X1'] for b in wording(node.right) or ['X1']]
    if isinstance(node, ast.IfExp):
        return wording(node.body)+wording(node.orelse)
    return []


def raised():
    for path in sorted((ROOT/'backend/app').rglob('*.py')):
        if path.name in INTERNAL:
            continue
        for node in ast.walk(ast.parse(path.read_text())):
            if isinstance(node, ast.Raise) and isinstance(node.exc, ast.Call):
                for arg in node.exc.args:
                    for text in wording(arg):
                        yield path.name, text


def test_messages_are_translated():
    source = TABLE.read_text()
    fixed = {m.replace("\\'", "'") for m in re.findall(r"^  '((?:[^'\\]|\\.)*)':", source, re.M)}
    patterns = [re.compile(p, re.S) for p in re.findall(r"RegExp\(\s*r'([^']*)'", source)]
    missing = sorted({f'{name}: {text}' for name, text in raised()
                      if text not in PROTOCOL and text not in fixed and text.rstrip('.') not in fixed
                      and not any(p.search(text) for p in patterns)})
    assert not missing, '\n'.join(missing)
