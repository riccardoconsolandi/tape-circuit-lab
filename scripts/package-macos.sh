#!/bin/zsh
set -eu
cd "${0:A:h:h}/frontend"
app="build/macos/TAPE Circuit Lab.app"
contents="$app/Contents"
mkdir -p "$contents"/{MacOS,Frameworks,Resources}
for framework in App FlutterMacOS; do
  ditto "build/native/$framework.framework" "$contents/Frameworks/$framework.framework"
  codesign --force --sign - --timestamp=none "$contents/Frameworks/$framework.framework"
done
xcrun swiftc -module-name Runner -target arm64-apple-macos12.0 -module-cache-path "$PWD/build/clang" -F "$PWD/build/native" -framework FlutterMacOS -Xlinker -rpath -Xlinker @executable_path/../Frameworks -O macos/Runner/*.swift macos/Flutter/GeneratedPluginRegistrant.swift -o "$contents/MacOS/tape_circuit_lab"
xcrun ibtool --compile "$contents/Resources/MainMenu.nib" macos/Runner/Base.lproj/MainMenu.xib --module Runner --minimum-deployment-target 12.0
sed -e 's/$(DEVELOPMENT_LANGUAGE)/en/g' -e 's/$(EXECUTABLE_NAME)/tape_circuit_lab/g' -e 's/$(PRODUCT_BUNDLE_IDENTIFIER)/local.tape.circuitlab/g' -e 's/$(PRODUCT_NAME)/TAPE Circuit Lab/g' -e 's/$(FLUTTER_BUILD_NAME)/0.1.0/g' -e 's/$(FLUTTER_BUILD_NUMBER)/1/g' -e 's/$(MACOSX_DEPLOYMENT_TARGET)/12.0/g' -e 's/$(PRODUCT_COPYRIGHT)//g' macos/Runner/Info.plist > "$contents/Info.plist"
plutil -lint "$contents/Info.plist"
codesign --force --sign - --timestamp=none --entitlements macos/Runner/Release.entitlements "$app"
codesign --verify --deep --strict --verbose=2 "$app"
codesign -d --entitlements - "$app"
