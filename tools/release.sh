#!/bin/sh
# Tworzy build/Kafelki.pkg (instalator) i build/Kafelki.zip. Nic nie instaluje.
# Buduje w folderze tymczasowym, żeby w plikach nie zostały ścieżki z Twojego Maca.
set -e
cd "$(dirname "$0")/.."
P="$PWD"
[ -z "$DEVELOPER_DIR" ] && [ -d /Applications/Xcode-beta.app ] && export DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer
T=$(mktemp -d /private/tmp/kafelki-release.XXXXXX)
ditto App "$T/src/App"; ditto Widget "$T/src/Widget"; ditto Shared "$T/src/Shared"
ditto Config "$T/src/Config"; ditto Kafelki.xcodeproj "$T/src/Kafelki.xcodeproj"
(cd "$T/src" && xcodebuild -project Kafelki.xcodeproj -target Kafelki -configuration Release \
    CURRENT_PROJECT_VERSION="$(date +%y%m%d%H%M)" SYMROOT="$T/out" OBJROOT="$T/obj" -quiet build)
A="$T/out/Release/Kafelki.app"
codesign --verify --deep --strict "$A"
V=$(plutil -extract CFBundleShortVersionString raw "$A/Contents/Info.plist")

mkdir -p build "$T/root" "$T/scripts" "$T/res"
ditto --norsrc --noextattr "$A" "$T/root/Kafelki.app"
cp installer/postinstall "$T/scripts/"
cp installer/resources/* "$T/res/"; cp LICENSE "$T/res/license.txt"
sips -z 160 160 docs/img/logo.png --out "$T/res/logo.png" >/dev/null
# Bez tego instalator mógłby nadpisać inną kopię aplikacji zamiast tej w Programach.
pkgbuild --analyze --root "$T/root" "$T/component.plist" >/dev/null
plutil -replace 0.BundleIsRelocatable -bool NO "$T/component.plist"
pkgbuild --root "$T/root" --component-plist "$T/component.plist" --scripts "$T/scripts" \
    --identifier pl.pulpit.pkg --version "$V" --install-location /Applications "$T/app.pkg" >/dev/null
productbuild --distribution installer/distribution.xml --resources "$T/res" --package-path "$T" "$P/build/Kafelki.pkg" >/dev/null
ditto -c -k --norsrc --noextattr --keepParent "$A" "$P/build/Kafelki.zip"

LS=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
pluginkit -r "$A/Contents/PlugIns/KafelkiWidgets.appex" 2>/dev/null || true
$LS -u "$A" 2>/dev/null || true
rm -rf "$T"
ls -lh build/Kafelki.pkg build/Kafelki.zip
