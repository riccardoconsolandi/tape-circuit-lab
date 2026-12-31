#!/usr/bin/env python3
"""Stage and relocate the macOS ARM64 runtime from prepared dependency trees."""

import argparse
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess

ROOT = Path(__file__).resolve().parents[1]
DEPS = ROOT / 'build/deps'
PAYLOAD = DEPS / 'python-pkg/Python_Framework.pkg/Payload'
VERSION = Path('Versions/3.13')
SYSTEM = ('/usr/lib/', '/System/Library/')
FORBIDDEN = re.compile(r'(?<= )(?:/opt/homebrew|/usr/local|/Users|/Library/Frameworks)(?:/|\s|$)')
MACHO = {
    bytes.fromhex(magic) for magic in (
        'feedface', 'cefaedfe', 'feedfacf', 'cffaedfe',
        'cafebabe', 'bebafeca', 'cafebabf', 'bfbafeca',
    )
}


def command(*args):
    return subprocess.check_output(args, text=True)


def machos(directory):
    for path in sorted(directory.rglob('*')):
        if path.is_file() and not path.is_symlink():
            with path.open('rb') as binary:
                if binary.read(4) in MACHO:
                    yield path


def load_commands(binary):
    return command('/usr/bin/otool', '-arch', 'arm64', '-l', binary)


def minimum(directory):
    versions = []
    for binary in machos(directory):
        loads = load_commands(binary)
        if match := FORBIDDEN.search(loads):
            raise RuntimeError(f'External path {match[0]} remains in {binary}')
        matches = re.findall(
            r'\bminos (\d+(?:\.\d+)+)|LC_VERSION_MIN_MACOSX\s+cmdsize \d+\s+version (\d+(?:\.\d+)+)',
            loads,
        )
        versions.extend((tuple(map(int, (a or b).split('.'))), binary) for a, b in matches)
        if not matches:
            raise RuntimeError(f'No arm64 macOS deployment target: {binary}')
    if not versions:
        raise RuntimeError(f'No Mach-O binaries in {directory}')
    version, _ = max(versions)
    return '.'.join(map(str, version))


def copy_tree(source, destination, *excluded):
    shutil.copytree(source, destination, symlinks=True, ignore=shutil.ignore_patterns(
        '__pycache__', '*.pyc', '.DS_Store', '_CodeSignature', *excluded,
    ))


def stage_python(source, target, packages):
    version = target / VERSION
    for part in ('Python', 'bin/python3.13', 'Resources/Info.plist'):
        destination = version / part
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source / VERSION / part, destination)
    copy_tree(source / VERSION / 'Resources/Python.app', version / 'Resources/Python.app')
    for name in ('Python', 'Resources'):
        (target / name).symlink_to(f'Versions/Current/{name}')
    (target / 'Versions/Current').symlink_to('3.13')
    lib = version / 'lib'
    copy_tree(source / VERSION / 'lib/python3.13', lib / 'python3.13',
              'test', 'idlelib', 'tkinter', '_tkinter*.so', 'ensurepip', 'config-*',
              'site-packages', 'turtledemo', 'turtle.py')
    site = lib / 'python3.13/site-packages'
    copy_tree(packages, site, 'bin')
    # Package test suites are dead weight; numpy.testing needs its own.
    for tests in [p for p in site.rglob('tests') if p.is_dir() and p.relative_to(site).parts[0] != 'numpy']:
        shutil.rmtree(tests, ignore_errors=True)


def stage_ngspice(source, target):
    (target / 'bin').mkdir(parents=True)
    shutil.copy2(source / 'bin/ngspice', target / 'bin/ngspice')
    scripts = target / 'share/ngspice/scripts'
    copy_tree(source / 'share/ngspice/scripts', scripts)
    models = re.findall(r'^\s*codemodel\s+.*[/\\]([^/\\\s]+\.cm)\s*$',
                        (scripts / 'spinit').read_text(), re.MULTILINE)
    if not models:
        raise RuntimeError(f'No XSPICE models listed by {source}/share/ngspice/scripts/spinit')
    lib = target / 'share/ngspice/models'
    lib.mkdir()
    for model in models:
        shutil.copy2(source / 'lib/ngspice' / model, lib / model)
    # Debug records name the folders of the build machine; signing follows in relocate().
    for binary in machos(target):
        subprocess.run(['/usr/bin/xcrun', 'strip', '-S', binary], check=True, stderr=subprocess.DEVNULL)
    (scripts / 'spinit').write_text(
        '* TAPE Circuit Lab startup for the bundled ngspice\n'
        'alias exit quit\nalias acct rusage all\nset x11lineararcs\n'
        'set ngdebug\nset askquit\nset num_threads=8\nunset osdi_enabled\n'
        'set strict_errorhandling\nif $?xspice_enabled\n'
        + ''.join(f' codemodel $SPICE_LIB_DIR/models/{model}\n' for model in models)
        + 'end\n'
    )


def relocate(runtime, origins):
    """Trace dependencies only within the configured staging sources."""
    def original(binary):
        for target, source in origins:
            if binary.is_relative_to(target):
                return source / binary.relative_to(target)
        return binary

    def expand(name, owner):
        for prefix in ('@loader_path/', '@executable_path/'):
            if name.startswith(prefix):
                return owner.parent / name.removeprefix(prefix)
        return Path(name)

    def locate(name, binary, rpaths):
        owner = original(binary)
        if name.startswith('@rpath/'):
            candidates = [expand(path, base) / name.removeprefix('@rpath/')
                          for path in rpaths for base in (binary, owner)]
        else:
            candidates = [expand(name, base) for base in (binary, owner)]
        # python.org records its installer destination as the framework ID.
        prefix = '/Library/Frameworks/Python.framework/'
        if name.startswith(prefix):
            candidates.append(origins[1][1] / name.removeprefix(prefix))
        for candidate in candidates:
            path = candidate.resolve()
            if path.is_file() and path.is_relative_to(runtime):
                return path
            for target, source in origins:
                if path.is_file() and path.is_relative_to(source):
                    local = target / path.relative_to(source)
                    if not local.exists():
                        local.parent.mkdir(parents=True, exist_ok=True)
                        shutil.copy2(path, local)
                        pending.append(local)
                    return local
        raise RuntimeError(f'Unresolved bundled dependency {name} in {binary}')

    pending = list(machos(runtime))
    for binary in pending:
        binary.chmod(binary.stat().st_mode | stat.S_IWUSR)
        archs = command('/usr/bin/lipo', '-archs', binary).split()
        if 'arm64' not in archs:
            raise RuntimeError(f'No arm64 slice in {binary}: {archs}')
        if len(archs) > 1:
            subprocess.run(['/usr/bin/lipo', binary, '-thin', 'arm64', '-output', binary], check=True)

        loads = load_commands(binary)
        rpaths = re.findall(r'cmd LC_RPATH\s+cmdsize \d+\s+path (.*?) \(offset', loads)
        ids = re.findall(r'cmd LC_ID_DYLIB\s+cmdsize \d+\s+name (.*?) \(offset', loads)
        linked = command('/usr/bin/otool', '-L', binary)
        dependencies = re.findall(r'^\s+(.*?) \(compatibility version', linked, re.MULTILINE)
        changes = []
        if ids:
            changes += ['-id', f'@loader_path/{binary.name}']
        for name in dict.fromkeys(dependencies):
            if name.startswith(SYSTEM) or name in ids:
                continue
            local = locate(name, binary, rpaths)
            relative = '@loader_path/' + os.path.relpath(local, binary.parent)
            if name != relative:
                changes += ['-change', name, relative]
        for path in dict.fromkeys(rpaths):
            if not path.startswith(SYSTEM):
                changes += ['-delete_rpath', path]
        if changes:
            subprocess.run(['/usr/bin/install_name_tool', *changes, binary], check=True)
        if match := FORBIDDEN.search(load_commands(binary)):
            raise RuntimeError(f'External path {match[0]} remains in {binary}')
        subprocess.run(['/usr/bin/codesign', '--force', '--sign', '-', '--timestamp=none', binary],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)


def clean_editor_rpaths(editor):
    """Remove host search paths from the copied editor, preserving its code."""
    for binary in machos(editor):
        loads = command('/usr/bin/otool', '-l', binary)
        rpaths = re.findall(r'cmd LC_RPATH\s+cmdsize \d+\s+path (.*?) \(offset', loads)
        paths = [path for path in dict.fromkeys(rpaths) if FORBIDDEN.search(' ' + path)]
        if paths:
            changes = [arg for path in paths for arg in ('-delete_rpath', path)]
            subprocess.run(['/usr/bin/install_name_tool', *changes, binary], check=True)
            signed = next((p for p in binary.parents if p.suffix == '.framework'), binary)
            subprocess.run(['/usr/bin/codesign', '--force', '--sign', '-', '--timestamp=none',
                            '--preserve-metadata=entitlements,identifier,flags', signed], check=True)
        if match := FORBIDDEN.search(command('/usr/bin/otool', '-l', binary)):
            raise RuntimeError(f'External path {match[0]} remains in {binary}')


def bundle(runtime):
    python_source = Path(os.environ.get('TAPE_BUNDLE_PYTHON', PAYLOAD)).resolve()
    ngspice_source = Path(os.environ.get('TAPE_BUNDLE_NGSPICE', DEPS / 'ngspice')).resolve()
    packages = (DEPS / 'site').resolve()
    python = runtime / 'Python.framework'
    ngspice = runtime / 'ngspice'
    site = python / VERSION / 'lib/python3.13/site-packages'
    stage_python(python_source, python, packages)
    stage_ngspice(ngspice_source, ngspice)
    relocate(runtime, [(site, packages), (python, python_source), (ngspice, ngspice_source)])
    home = python / VERSION
    subprocess.run(['/usr/bin/codesign', '--force', '--sign', '-', '--timestamp=none',
                    home / 'Resources/Python.app'], check=True)
    env = {key: value for key, value in os.environ.items() if not key.startswith('PYTHON')}
    env.update(PYTHONHOME=str(home), PYTHONNOUSERSITE='1', PYTHONDONTWRITEBYTECODE='1')
    subprocess.run([home / 'bin/python3.13', '-m', 'compileall', '-q',
                    '--invalidation-mode', 'unchecked-hash', '-s', runtime, '-p', '/TAPE',
                    runtime], env=env, check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--minimum-only', action='store_true',
                        help='inspect the ARM64 Mach-O deployment targets of an existing tree')
    parser.add_argument('--clean-editor-rpaths', action='store_true',
                        help='remove forbidden host rpaths from a copied editor bundle')
    args = parser.parse_args()
    directory = args.directory.resolve()
    if args.clean_editor_rpaths:
        clean_editor_rpaths(directory)
        return
    if not args.minimum_only:
        bundle(directory)
    print(minimum(directory))


if __name__ == '__main__':
    main()
