#!/bin/zsh
set -eu
cd "${0:A:h:h}"
export PATH="/usr/bin:$HOME/development/flutter/bin:/opt/homebrew/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true
mkdir -p docs/evidence
./Start.command --test >docs/evidence/backend.txt
grep -q 'skipped' docs/evidence/backend.txt && exit 1
./Start.command --live-check >docs/evidence/live.txt
(cd frontend; flutter analyze --no-pub; flutter test --no-pub --reporter expanded) >docs/evidence/flutter.txt 2>&1
scripts/test-editor.sh >docs/evidence/editor.txt 2>&1
scripts/build-local.sh >docs/evidence/build.txt 2>&1
