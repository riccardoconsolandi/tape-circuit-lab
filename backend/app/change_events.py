"""What a saved change means for a client that follows the detailed event stream."""

# Only /ws/events carries these: the editor's /events keeps one message per change.
DETAIL_ONLY = frozenset({
    'circuit.revision.created', 'component.added', 'component.updated',
    'component.removed', 'analysis.completed', 'model.imported',
})
# One solver run. Every other job mode derives an analysis from the solves.
SOLVES = frozenset({'op', 'dc', 'ac', 'tran', 'noise', 'temperature', 'current'})
# These bring back a circuit the project already had, models included.
RESTORES = frozenset({'undo', 'redo', 'open', 'recover'})


def changes(previous, circuit, op):
    """Events of a new revision, each with the ids of the parts it concerns."""
    before = {p.id: p for p in previous.parts}
    after = {p.id: p for p in circuit.parts}
    events = [('circuit.revision.created', {})]
    for name, ids in (
        ('component.added', [i for i in after if i not in before]),
        ('component.updated', [i for i in after if i in before and after[i] != before[i]]),
        ('component.removed', [i for i in before if i not in after]),
    ):
        if ids:
            events.append((name, {'components': ids}))
    if op not in RESTORES:
        # A .model or .subckt text is a definition that came from outside.
        known = {p.model for p in previous.parts}
        imported = [p.id for p in circuit.parts
                    if p.model.lstrip().startswith('.') and p.model not in known]
        if imported:
            events.append(('model.imported', {'components': imported}))
    return events
