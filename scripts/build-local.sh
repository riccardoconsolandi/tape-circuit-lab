#!/bin/zsh
set -eu
cd "${0:A:h:h}"
source scripts/python.sh
tape_find_python "$PWD"
export PATH="/usr/bin:$HOME/development/flutter/bin:/opt/homebrew/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true
(cd frontend && flutter build macos --release --no-pub)
app="TAPE Circuit Lab.app"
client=frontend/build/macos/Build/Products/Release/tape_circuit_lab.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
ditto "$client" "$app/Contents/Resources/Editor.app"
# Debug records name the folders of the build machine.
xcrun strip -S -x "$app/Contents/Resources/Editor.app/Contents/MacOS/tape_circuit_lab"
codesign --force --sign - --timestamp=none --preserve-metadata=entitlements,identifier,flags \
  "$app/Contents/Resources/Editor.app"
cp "$client/Contents/Resources/AppIcon.icns" "$app/Contents/Resources/AppIcon.icns"
# Copy only runtime source, definitions and resolved local dependencies.
runtime="$app/Contents/Resources/Runtime"
mkdir -p "$runtime/backend/app" "$runtime/scripts" "$runtime/library" \
  "$runtime/backend/.local-packages" "$runtime/backend/.venv/lib/python3.13/site-packages"
for pair in 'backend/app' 'library' 'backend/.local-packages' 'backend/.venv/lib/python3.13/site-packages'; do
  /usr/bin/rsync -a --delete --exclude __pycache__ --exclude '*.pyc' \
    --exclude inactive --exclude bin "$pair/" "$runtime/$pair/"
done
cp scripts/start.py scripts/mcp.py scripts/check_rc.py scripts/python.sh "$runtime/scripts/"
cp scripts/start-bundled.command "$runtime/Start.command"
cp LICENSE docs/THIRD_PARTY_LICENSES.md docs/THIRD_PARTY_NOTICES.md "$app/Contents/Resources/"
/usr/bin/rsync -a --delete --exclude .DS_Store docs/licenses/ "$app/Contents/Resources/licenses/"
chmod +x "$runtime/Start.command"
"$python" scripts/bundle_packages.py "$runtime/backend/.packages"
"$python" scripts/release_source_hash.py > "$runtime/source.sha256"
xcrun swiftc -O -target arm64-apple-macos12.0 scripts/launcher.swift -o "$app/Contents/MacOS/TapeLauncher"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>TapeLauncher</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>local.tape.circuitlab.launcher</string>
<key>CFBundleName</key><string>TAPE Circuit Lab</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.1.0</string>
<key>CFBundleVersion</key><string>2</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --verbose=2 "$app"
