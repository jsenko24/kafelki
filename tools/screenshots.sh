#!/bin/sh
set -e
cd "$(dirname "$0")/.."
[ -z "$DEVELOPER_DIR" ] && [ -d /Applications/Xcode-beta.app ] && export DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer
mkdir -p build/shots docs/img
python3 -I tools/sample.py build/shots/data
# Plik widżetu Spotify ma własne wejście tylko w Generated.swift, więc tu go nie ma.
xcrun swiftc -parse-as-library -swift-version 5 -o build/shots/render Shared/*.swift Widget/Card.swift Widget/Actions.swift Widget/Catalog.swift Widget/Intents.swift Widget/SpotifyWidget.swift tools/screenshots.swift
KAFELKI_SAMPLE="$PWD/build/shots/data" build/shots/render docs/img
