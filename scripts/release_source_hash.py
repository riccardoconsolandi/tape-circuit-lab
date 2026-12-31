"""Hash shipped inputs so the release gate detects stale app builds."""
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TREES = ('backend/app', 'library', 'frontend/lib', 'frontend/macos/Runner',
         'frontend/macos/Runner.xcodeproj', 'frontend/macos/Runner.xcworkspace', 'docs/licenses')
FILES = ('frontend/pubspec.yaml', 'frontend/pubspec.lock', 'scripts/start.py',
         'scripts/mcp.py', 'scripts/python.sh', 'scripts/bundle_runtime.py',
         'scripts/macos-runtime-requirements.txt', 'scripts/check_rc.py', 'scripts/start-bundled.command',
         'scripts/launcher.swift', 'scripts/build-local.sh', 'scripts/release_source_hash.py',
         'LICENSE', 'docs/THIRD_PARTY_LICENSES.md', 'docs/THIRD_PARTY_NOTICES.md',
         'frontend/macos/Flutter/GeneratedPluginRegistrant.swift')


def source_hash():
    digest = hashlib.sha256()
    paths = [ROOT / x for x in FILES]
    for folder in TREES:
        paths.extend(p for p in (ROOT / folder).rglob('*') if p.is_file()
                     and not {'__pycache__', 'xcuserdata'}.intersection(p.parts)
                     and p.suffix != '.pyc' and p.name != '.DS_Store')
    for path in sorted(paths):
        digest.update(str(path.relative_to(ROOT)).encode() + b'\0')
        with path.open('rb') as f:
            digest.update(hashlib.file_digest(f, 'sha256').digest())
    return digest.hexdigest()


if __name__ == '__main__':
    print(source_hash())
