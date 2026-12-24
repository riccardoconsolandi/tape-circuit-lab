"""One JSON line per event, for diagnosis, in <data>/logs/tape.log.

A line holds names, outcomes, counts, durations and identifiers. It never holds a
circuit, a netlist, a file name, an error text (which can quote any of them) or a
credential, so the file can be shown to someone else when a fault is reported.
"""
from datetime import datetime, timezone
import json
import logging
from logging.handlers import RotatingFileHandler
from pathlib import Path

MAX_BYTES, KEPT_FILES = 1_000_000, 3

logger = logging.getLogger('tape')
logger.setLevel(logging.INFO)
logger.propagate = False
logger.addHandler(logging.NullHandler())


def configure(directory):
    """Write under `directory`. A folder that cannot be written never stops the service."""
    for handler in list(logger.handlers):
        logger.removeHandler(handler)
        handler.close()
    try:
        folder = Path(directory) / 'logs'
        folder.mkdir(parents=True, exist_ok=True)
        handler = RotatingFileHandler(folder / 'tape.log', maxBytes=MAX_BYTES,
                                      backupCount=KEPT_FILES, encoding='utf-8', delay=True)
    except OSError:
        handler = logging.StreamHandler()
    handler.setFormatter(logging.Formatter('%(message)s'))
    logger.addHandler(handler)


def log(event, **fields):
    """Record `event`; every field must be free of user content (see the module note)."""
    moment = datetime.now(timezone.utc).isoformat(timespec='milliseconds')
    logger.info(json.dumps(dict(time=moment, event=event, **fields), default=str,
                           separators=(',', ':')))
