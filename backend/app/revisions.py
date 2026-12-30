"""What differs between two stored revisions of the open circuit."""
PLACE = ('x', 'y', 'vertical', 'reversed')
SECTIONS = ('notes', 'annotations', 'areas', 'layouts', 'audio', 'analysis_settings', 'live', 'mains')


def compare(before, after):
    """Differences from `before` to `after`, part by part and in circuit order.

    Positions are reported as `moved`, because they never change a result.
    """
    old, new = before.model_dump(), after.model_dump()
    a, b = ({p['id']: p for p in c['parts']} for c in (old, new))
    changed, moved = [], []
    for name in a.keys() & b.keys():
        fields = {k: [a[name].get(k), b[name].get(k)] for k in {**a[name], **b[name]}
                  if a[name].get(k) != b[name].get(k)}
        if any(k in PLACE for k in fields):
            moved.append(name)
        fields = {k: v for k, v in fields.items() if k not in PLACE}
        if fields:
            changed.append(dict(id=name, fields=fields))
    order = list(b)
    return dict(added=[b[k] for k in b if k not in a], removed=[a[k] for k in a if k not in b],
                changed=sorted(changed, key=lambda row: order.index(row['id'])),
                moved=sorted(moved, key=order.index),
                sections=[k for k in SECTIONS if old.get(k) != new.get(k)])
