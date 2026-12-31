"""Analyses that were run, kept with the project until another circuit replaces it.

One result per mode, the latest. `current` is the draft; a named save copies it."""
import hashlib
import json

MAX_RESULT = 1_500_000


def fingerprint(circuit):
    """What a result depends on: the electrical content, not where symbols are drawn."""
    data = circuit.model_dump(mode='json', include={'parts', 'mains'})
    for part in data['parts']:
        for key in ('x', 'y', 'rotation', 'mirror'):
            part.pop(key, None)
    return hashlib.sha256(json.dumps(data, sort_keys=True).encode()).hexdigest()


def keep(store, circuit, result):
    mode = result.get('mode')
    if not isinstance(mode, str) or not mode.replace('_', '').isalpha():
        return
    # Audio samples are large and are not an analysis: the source WAV travels on its own.
    kept = {key: value for key, value in result.items() if key not in ('wav', 'job')}
    body = json.dumps(dict(fingerprint=fingerprint(circuit), result=kept), allow_nan=False)
    if len(body) <= MAX_RESULT:
        store.put_analysis('current', mode, body)


def analyses(store, circuit, name='current'):
    """mode -> result, with `stale` when the circuit is no longer the one it was run on."""
    mark = fingerprint(circuit)
    found = {}
    for mode, body in store.analyses(name):
        entry = json.loads(body)
        found[mode] = dict(result=entry['result'], stale=entry['fingerprint'] != mark)
    return found
