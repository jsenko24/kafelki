#!/bin/sh
# Buduje Kafelki i instaluje w /Applications. Wymaga Xcode 16 lub nowszego.
set -e
cd "$(dirname "$0")"
[ -z "$DEVELOPER_DIR" ] && [ -d /Applications/Xcode-beta.app ] && export DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer
xcodebuild -project Kafelki.xcodeproj -target Kafelki -configuration Release CURRENT_PROJECT_VERSION="$(date +%y%m%d%H%M)" SYMROOT="$PWD/build" OBJROOT="$PWD/build/obj" -quiet build
killall Kafelki 2>/dev/null || true
rm -rf /Applications/Kafelki.app
ditto build/Release/Kafelki.app /Applications/Kafelki.app
open /Applications/Kafelki.app
