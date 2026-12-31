"""Smart Probe panel arrangement: interface state stored beside the project, never in it.

It carries no electrical data, so saving it creates no revision and runs no simulation.
"""
import json
import os

from pydantic import BaseModel, ConfigDict, Field, TypeAdapter


class Panel(BaseModel):
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)
    component: str = Field(pattern=r'^[A-Z][1-9][0-9]{0,5}$')
    terminal: str = Field(pattern=r'^[a-r]$')
    x: float = Field(ge=0, le=10000)
    y: float = Field(ge=0, le=10000)
    width: float = Field(ge=160, le=640)
    height: float = Field(ge=110, le=480)
    time: bool = False
    # Node the output is compared with; absent compares with the source's node.
    reference: str | None = Field(default=None, min_length=1, max_length=64)


PANELS = TypeAdapter(list[Panel])
NAME = 'probe-layout.json'


def _checked(panels):
    if not isinstance(panels, list) or len(panels) > 6:
        raise ValueError('Expected at most six probe panels')
    return [p.model_dump(exclude_none=True) for p in PANELS.validate_python(panels)]


def read(directory):
    """A missing or damaged file means no panels; it is never a project error."""
    try:
        with open(directory / NAME, 'rb') as stream:
            return _checked(json.loads(stream.read(20_000)))
    except (OSError, ValueError):
        return []


def write(directory, panels):
    checked = _checked(panels)
    part = directory / (NAME + '.part')
    part.write_text(json.dumps(checked))
    os.replace(part, directory / NAME)
    return checked
