"""Copy the numerical packages used by the backend into the app, from the local Python only."""
from importlib import metadata
from pathlib import Path
import shutil
import sys

PACKAGES = ('numpy', 'scipy', 'sympy', 'mpmath', 'soundfile')


def main(target):
    target = Path(target)
    shutil.rmtree(target, ignore_errors=True)
    target.mkdir(parents=True)
    for name in PACKAGES:
        dist = metadata.distribution(name)
        base = Path(dist.locate_file('')).resolve()
        for item in dist.files or ():
            source = (base/item).resolve()
            # Scripts live outside the package folder. numpy.testing needs its own tests folder.
            if (not source.is_file() or not source.is_relative_to(base)
                    or '__pycache__' in item.parts
                    or (name != 'numpy' and 'tests' in item.parts)
                    or item.name in ('direct_url.json', 'RECORD', 'INSTALLER')):
                continue
            destination = target/item
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, destination)
        print(name, dist.version)


if __name__ == '__main__':
    main(sys.argv[1])
