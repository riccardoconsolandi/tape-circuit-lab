#!/usr/bin/env python3
"""Release gate. Exit code 0 only when every mandatory check passes.

Standard library only. Runs the real backend suite (ngspice), MCP live check,
Flutter analyzer and tests, the isolated editor integration, the documentation
set, and the native bundle. Use --full to rebuild the bundle before bundle verification,
--automated-only to omit native signoff, and --quick to skip the slow integration runs (never valid for release).
Manual checks are recorded in docs/evidence/manual-checks.md and are listed,
not simulated, by this script.
"""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path
from release_source_hash import source_hash

ROOT = Path(__file__).resolve().parent.parent
EVIDENCE = ROOT / 'docs' / 'evidence'
ENV = dict(os.environ, FLUTTER_SUPPRESS_ANALYTICS='true',
           PATH=f"/usr/bin:{Path.home()}/development/flutter/bin:/opt/homebrew/bin:{os.environ.get('PATH', '')}")
results = []


def run(name, cmd, cwd=ROOT, must=None, forbid=None, timeout=1800):
    start = time.time()
    try:
        p = subprocess.run(cmd, cwd=cwd, env=ENV, text=True, capture_output=True, timeout=timeout)
        out, code = p.stdout + p.stderr, p.returncode
    except (OSError, subprocess.TimeoutExpired) as e:
        out, code = str(e), 1
    ok = code == 0
    if ok and must and not re.search(must, out):
        ok = False
        out += f'\n[verify_release] missing expected output: {must}'
    if ok and forbid and re.search(forbid, out):
        ok = False
        out += f'\n[verify_release] forbidden output present: {forbid}'
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    (EVIDENCE / f'release-{name}.txt').write_text(generic(out))
    results.append((name, ok, f'{time.time() - start:.0f}s'))
    return ok


def check(name, ok, detail=''):
    results.append((name, bool(ok), detail))
    return ok


def docs_and_files():
    required = ['AGENTS.md', 'README.md', 'Start.command', 'docs/PRODUCT_SPEC.md', 'docs/PLANS.md',
                'docs/ROADMAP.md', 'docs/TASKS.md', 'docs/PROGRESS.md', 'docs/ACCEPTANCE_CRITERIA.md',
                'docs/BUGS.md', 'docs/DECISIONS.md', 'docs/VALIDATION_REPORT.md', 'docs/USER_MANUAL.md',
                'docs/MCP.md', 'docs/API.md', 'docs/COMPONENT_LIBRARY.md', 'docs/physical-specification.md',
                'CLAUDE.md', 'CHANGELOG.md', 'docs/TRACEABILITY.md', 'docs/UI_UX_3D_SPECIFICATION.md',
                'docs/SMART_PROBE_SPECIFICATION.md',
                'scripts/mcp.py', 'scripts/live_check.py']
    missing = [f for f in required if not (ROOT / f).is_file()]
    check('required-files', not missing, 'missing: ' + ', '.join(missing) if missing else f'{len(required)} present')
    # No temporary Starlette fallback may remain: FastAPI must import.
    leftovers = [str(p.relative_to(ROOT)) for p in (ROOT / 'backend' / 'app').rglob('*.py')
                 if re.search(r'fallback.*starlette|starlette.*fallback', p.read_text(), re.I)]
    check('no-starlette-fallback', not leftovers, ', '.join(leftovers))
    # Ledger labels and old manual logs are not proof for this build.
    check('traceability-documented', (ROOT/'docs/TRACEABILITY.md').is_file())


# Text that would identify the author, a machine or an account in a published copy.
PRIVATE = re.compile(
    rb'/Users/(?!runner\b|Shared\b|name\b|you\b)[A-Za-z0-9._-]+|/Volumes/[A-Za-z0-9._-]+|'
    rb'sk-[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|'
    rb'AIza[0-9A-Za-z_-]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY|Bearer [A-Za-z0-9_-]{32,}')
# Untracked in .gitignore: local dependencies, builds, sessions and tool state.
UNPUBLISHED = {'.venv', '.flutter', '.wheels', '__pycache__', '.pytest_cache', '.dart_tool', 'build',
               '.pub', '.home', 'projects', '.local-packages', '.qwen4', '_archive', 'ephemeral', 'Pods', 'xcuserdata',
               'TAPE Circuit Lab.app', '.python-path', '.idea', '.DS_Store', '.external-access',
               'PROMPT_COMPONENTI.md', 'HANDOVER.md',
               # Git's own metadata (remote URL, author) is local, not a project file.
               '.git'}


def private_text(data):
    found = {m.decode(errors='replace') for m in PRIVATE.findall(data)}
    user = Path.home().name.encode()
    if len(user) > 3 and user.lower() in data.lower():
        found.add('user name')
    return found


def generic(text):
    """Evidence names no machine: paths of this checkout, home and Python become placeholders."""
    text = text.replace(str(Path(sys.executable)), '<python>').replace(str(ROOT), '<project>')
    text = text.replace(str(Path.home()), '~').replace(Path.home().name, '<user>')
    return re.sub(r'/Volumes/[^\s\'":]*', '<volume>', text)


def no_personal_data():
    problems = []
    for folder, names, files in os.walk(ROOT):
        names[:] = [n for n in names if n not in UNPUBLISHED and not n.startswith(('.native-', '.qa-'))]
        for name in files:
            path = Path(folder)/name
            if (name in UNPUBLISHED or name.startswith('.session') or path.suffix == '.log'
                    or '.sqlite' in name or path.is_symlink()):
                continue
            if private_text(path.read_bytes()):
                problems.append(str(path.relative_to(ROOT)))
    check('no-personal-data', not problems, ', '.join(sorted(problems)[:6]) or 'project files name no person or machine')


def bundle_personal_data():
    """Third-party files keep their own build paths; ours and the editor must hold none of this Mac."""
    app, home = ROOT/'TAPE Circuit Lab.app', Path.home()
    marks = [str(ROOT).encode(), str(home).encode(), home.name.lower().encode()]
    problems = [str(p.relative_to(app)) for p in app.rglob('*') if p.is_file() and not p.is_symlink()
                and any(m in (data := p.read_bytes()) or m in data.lower() for m in marks)]
    check('bundle-no-personal-data', not problems, ', '.join(problems[:4]))


MANUAL_IDS = {
    'P0-01', 'P0-02', 'P0-03', 'P0-04', 'P0-05', 'P0-06',
    'P1-01', 'P1-02', 'P1-03', 'P1-04', 'P1-05', 'P1-06', 'P1-07', 'P1-08',
    'UX01', 'UX02', 'UX03', 'UX04', 'UX05', 'UX06',
    '3D01', '3D02', '3D03', '3D04', '3D05', '3D06', '3D07', '3D08', '3D09', '3D10',
    'SP01', 'SP02', 'SP03',
    'U01', 'U02', 'U03', 'U04', 'U05', 'U06',
    'P0-07', 'RELEASE-NATIVE',
}


def bundle_fingerprint():
    bundle = ROOT/'TAPE Circuit Lab.app'
    digest = hashlib.sha256()
    for path in sorted(bundle.rglob('*')):
        if path.is_symlink():
            digest.update(str(path.relative_to(bundle)).encode() + b'\0')
            digest.update(os.readlink(path).encode() + b'\0')
        elif path.is_file():
            digest.update(str(path.relative_to(bundle)).encode() + b'\0')
            with path.open('rb') as f:
                digest.update(hashlib.file_digest(f, 'sha256').digest())
    return digest.hexdigest()


def manual_release():
    try:
        record = json.loads((EVIDENCE/'native-release-signoff.json').read_text())
        checks = record['checks']
        assert record['bundle_sha256'] == bundle_fingerprint(), 'Build differs from signed-off bundle'
        for key in MANUAL_IDS:
            item = checks[key]
            assert item['status'] == 'PASS', f'{key} is not passed'
            assert len(item['observation'].strip()) >= 20, f'{key} needs a direct observation'
            evidence = ROOT/item['evidence']
            assert evidence.is_file() and evidence.stat().st_size, f'{key} has no evidence file'
        rows = (ROOT/'docs/TRACEABILITY.md').read_text().splitlines()
        for key in MANUAL_IDS:
            row = next(line for line in rows if line.startswith('| '+key+' |'))
            assert row.rstrip().endswith('| PASS |'), f'{key} is not passed in traceability'
        check('native-and-traceability-signoff', True, 'All required observations match the bundle')
    except (OSError, ValueError, AssertionError, StopIteration, KeyError) as exc:
        check('native-and-traceability-signoff', False, str(exc))



def native_bundle():
    app = ROOT / 'TAPE Circuit Lab.app'
    check('app-bundle-exists', (app / 'Contents' / 'Info.plist').is_file())
    if shutil.which('codesign'):
        run('codesign-verify', ['codesign', '--verify', '--deep', '--strict', str(app)])
    else:
        check('codesign-verify', False, 'codesign unavailable')
    check('bundled-runtime', (app/'Contents/Resources/Runtime/backend/app/main.py').is_file())
    check('bundled-catalog', (app/'Contents/Resources/Runtime/library/packages/catalog.json').is_file())
    manifest = app/'Contents/Resources/Runtime/source.sha256'
    check('source-matches-package', manifest.is_file() and manifest.read_text().strip()==source_hash(),
          'Rebuild required after any shipped source changes')
    arch = subprocess.run(['file', str(app / 'Contents' / 'MacOS' / 'TapeLauncher')],
                          capture_output=True, text=True).stdout if (app / 'Contents' / 'MacOS').is_dir() else ''
    check('bundle-arm64', 'arm64' in arch, arch.strip()[-60:])


def main():
    options = {'--fingerprint', '--quick', '--full', '--automated-only'}
    if unknown := set(sys.argv[1:]) - options:
        print('Unknown option:', *sorted(unknown))
        print('Usage: verify_release.py', *(f'[{o}]' for o in sorted(options)))
        return 2
    if '--fingerprint' in sys.argv:
        print(bundle_fingerprint())
        return 0
    quick, full = '--quick' in sys.argv, '--full' in sys.argv
    automated_only = '--automated-only' in sys.argv
    docs_and_files()
    no_personal_data()
    run('arb-parity', [sys.executable, '-I', 'scripts/check_arb_parity.py'], must='ARB catalogs are in parity')
    run('arb-parity-tests', [sys.executable, '-I', '-m', 'unittest', 'discover', '-s', 'scripts/tests', '-p', 'test_arb_parity.py'], must='OK')
    run('backend-suite', ['./Start.command', '--test'], must=r'\d+ passed', forbid=r'\d+ (failed|skipped|error)')
    run('flutter-analyze', ['flutter', 'analyze', '--no-pub'], cwd=ROOT / 'frontend', must='No issues found')
    run('flutter-test', ['flutter', 'test', '--no-pub'], cwd=ROOT / 'frontend', must='All tests passed')
    if not quick:
        run('mcp-live-check', ['./Start.command', '--live-check'], must=r'(?s)Scenarios: 17 circuit/board pairs.*Extended analyses: .*PASS: .*observed revisions')
        run('editor-integration', ['scripts/test-editor.sh'], must='All tests passed')
        run('jumper-live-integration', ['/usr/bin/env', 'TAPE_EDITOR_TEST_FILE=test/live_jumper_test.dart', 'scripts/test-editor.sh'], must='All tests passed')
        run('assembly-3d-live-integration', ['/usr/bin/env', 'TAPE_EDITOR_TEST_FILE=test/live_assembly_3d_test.dart', 'scripts/test-editor.sh'], must='All tests passed')
        run('presentation-live-integration', ['/usr/bin/env', 'TAPE_EDITOR_TEST_FILE=test/live_presentation_test.dart', 'scripts/test-editor.sh'], must='All tests passed')
        run('scope-live-integration', ['/usr/bin/env', 'TAPE_EDITOR_TEST_FILE=test/live_scope_test.dart', 'scripts/test-editor.sh'], must='All tests passed')
    if full:
        run('native-build', ['scripts/build-local.sh'], timeout=3000)
    native_bundle()
    bundle_personal_data()
    if not quick:
        run('packaged-runtime', [sys.executable, 'scripts/verify_packaged_runtime.py'],
            must=r'(?s)PASS: packaged external access.*PASS: relocated package session and loopback port closed')
    if not automated_only:
        manual_release()
    width = max(len(n) for n, _, _ in results)
    for n, ok, d in results:
        print(f"{'PASS' if ok else 'FAIL'}  {n.ljust(width)}  {d}")
    failed = [n for n, ok, _ in results if not ok]
    if quick:
        print('NOTE: --quick skipped integration checks; this run is not a release verification.')
        failed.append('quick-mode')
    outcome = 'FAILED ' + ', '.join(failed) if failed else (
        'AUTOMATED CHECKS PASSED; NATIVE SIGNOFF REQUIRED' if automated_only
        else 'ALL RELEASE CHECKS PASSED')
    print('RESULT:', outcome)
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
