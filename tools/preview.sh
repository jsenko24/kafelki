#!/bin/sh
set -e
cd "$(dirname "$0")/.."
[ -z "$DEVELOPER_DIR" ] && [ -d /Applications/Xcode-beta.app ] && export DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer
mkdir -p build/preview
xcrun swiftc -parse-as-library -swift-version 5 -o build/preview/render Shared/*.swift Widget/Card.swift Widget/Actions.swift Widget/Catalog.swift tools/preview.swift
build/preview/render build/preview $(sed -n 's/.*StaticConfiguration(kind: "\([^"]*\)".*/\1/p' Widget/SpotifyWidget.swift)
