"""Atomic edits shared between local UI and MCP. No SPICE text execution."""
from typing import Literal
from pydantic import StrictFloat, BaseModel, ConfigDict, Field
from .core import PINS, Circuit, Part


class Edit(BaseModel):
    model_config = ConfigDict(extra='forbid')
    op: Literal['add', 'remove', 'update', 'value', 'rename', 'connect', 'ground']
    id: str | None = None
    part: Part | None = None
    fields: dict | None = None
    value: StrictFloat | str | None = None
    old: str | None = None
    new: str | None = None
    pin: Literal[tuple(PINS)] = 'a'
    other: str | None = None
    terminal: Literal[tuple(PINS)] = 'a'


def free_spot(parts, areas=()):
    """Where to draw a part sent without a position: rows from the top left, clear of the others.

    With areas on the sheet the rows start below them: a new part never joins an old block."""
    taken = [(p['x'], p['y']) for p in parts]
    top = max((a.y+a.height for a in areas), default=-60)+160
    return next((x, y) for y in range(top, top+100_000, 140) for x in range(100, 1000, 160)
                if all(abs(x - u) >= 120 or abs(y - v) >= 100 for u, v in taken))


class Transaction(BaseModel):
    edits: list[Edit] = Field(min_length=1, max_length=512)

    def apply(self, circuit):
        parts = {p.id: p.model_dump() for p in circuit.parts}
        for change in self.edits:
            if change.op == 'add':
                if not change.part or change.part.id in parts:
                    raise ValueError('Missing or duplicate component')
                added = change.part.model_dump()
                if not {'x', 'y'} & change.part.model_fields_set:
                    added['x'], added['y'] = free_spot(parts.values(), circuit.areas)
                parts[change.part.id] = added
                continue
            if change.op != 'rename' and change.id not in parts:
                raise ValueError('Unknown component')
            if change.op == 'remove':
                del parts[change.id]
            elif change.op in ('update', 'value'):
                fields = change.fields if change.op == 'update' else {'value': change.value}
                if not fields or 'id' in fields:
                    raise ValueError('Expected mutable component fields')
                parts[change.id].update(fields)
                Part.model_validate(parts[change.id])
            else:
                old, new = change.old, change.new
                if change.op != 'rename':
                    old = parts[change.id].get(change.pin)
                    new = '0' if change.op == 'ground' else parts[change.other].get(change.terminal)
                    if old == '0':
                        old, new = new, old
                if not old or not new or (old == '0' and new != '0'):
                    raise ValueError('Invalid net or terminal')
                found = False
                for part in parts.values():
                    for pin in PINS:
                        if part.get(pin) == old:
                            part[pin] = new
                            found = True
                if not found:
                    raise ValueError('Unknown net')
        return Circuit.model_validate(dict(circuit.model_dump(), parts=list(parts.values())))
