#!/bin/zsh
set -eu
cd "${0:A:h:h}"
source scripts/python.sh
tape_find_python "$PWD"
export PATH="/usr/bin:$HOME/development/flutter/bin:/opt/homebrew/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true
if [[ -n "${TAPE_EDITOR_PREBUILT:-}" ]]; then
  client="${TAPE_EDITOR_PREBUILT:A}"
else
  (cd frontend && flutter build macos --release --no-pub)
  client=frontend/build/macos/Build/Products/Release/tape_circuit_lab.app
fi
destination="${TAPE_APP_OUT:-TAPE Circuit Lab.app}"
destination="${destination:A}"
[[ "$client" != "$destination" && "$client" != "$destination/"* ]] || {
  # A prebuilt editor inside the destination is safe only when copied elsewhere.
  print -u2 'Set TAPE_APP_OUT outside the source editor bundle.'
  exit 1
}
mkdir -p "${destination:h}"
stage=$(mktemp -d "${destination:h}/.tape-build.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
app="$stage/${destination:t}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
ditto "$client" "$app/Contents/Resources/Editor.app"
editor="$app/Contents/Resources/Editor.app"
if [[ -z "${TAPE_EDITOR_PREBUILT:-}" ]]; then
  xcrun strip -S -x "$editor/Contents/MacOS/tape_circuit_lab"
  codesign --force --sign - --timestamp=none --preserve-metadata=entitlements,identifier,flags "$editor"
fi
cp "$client/Contents/Resources/AppIcon.icns" "$app/Contents/Resources/AppIcon.icns"
# Copy only runtime source, definitions and resolved local dependencies.
runtime="$app/Contents/Resources/Runtime"
mkdir -p "$runtime/backend/app" "$runtime/scripts" "$runtime/library"
for pair in backend/app library; do
  /usr/bin/rsync -a --delete --exclude __pycache__ --exclude '*.pyc' \
    --exclude inactive --exclude bin --exclude .DS_Store "$pair/" "$runtime/$pair/"
done
cp scripts/start.py scripts/mcp.py scripts/check_rc.py scripts/python.sh "$runtime/scripts/"
cp scripts/start-bundled.command "$runtime/Start.command"
cp LICENSE docs/THIRD_PARTY_LICENSES.md docs/THIRD_PARTY_NOTICES.md "$app/Contents/Resources/"
/usr/bin/rsync -a --delete --exclude .DS_Store docs/licenses/ "$app/Contents/Resources/licenses/"
chmod +x "$runtime/Start.command"
runtime_minimum=$("$python" scripts/bundle_runtime.py "$runtime")
print "Bundled runtime minimum macOS: $runtime_minimum"
"$python" scripts/release_source_hash.py > "$runtime/source.sha256"
xcrun swiftc -O -target arm64-apple-macos12.0 -module-cache-path "$stage/swift-cache" scripts/launcher.swift -o "$app/Contents/MacOS/TapeLauncher"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>TapeLauncher</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>local.tape.circuitlab.launcher</string>
<key>CFBundleName</key><string>TAPE Circuit Lab</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.2.0</string>
<key>CFBundleVersion</key><string>3</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
"$python" scripts/bundle_runtime.py --clean-editor-rpaths "$editor"
minimum=$("$python" scripts/bundle_runtime.py --minimum-only "$app")
plutil -replace LSMinimumSystemVersion -string "$minimum" "$editor/Contents/Info.plist" 2>/dev/null \
  || plutil -insert LSMinimumSystemVersion -string "$minimum" "$editor/Contents/Info.plist"
codesign --force --sign - --timestamp=none --preserve-metadata=entitlements,identifier,flags "$editor"
plutil -insert LSMinimumSystemVersion -string "$minimum" "$app/Contents/Info.plist"
print "Application minimum macOS: $minimum"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --verbose=2 "$app"
if [[ -e "$destination" ]]; then
  mv "$destination" "$stage/previous.app"
fi
if ! mv "$app" "$destination"; then
  if [[ -e "$stage/previous.app" ]]; then
    mv "$stage/previous.app" "$destination" || trap - EXIT
  fi
  exit 1
fi
