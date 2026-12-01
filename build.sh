#!/bin/zsh
# Builds "Caffeinate Toggle.app" next to this script.
set -euo pipefail
here="${0:A:h}"
app="$here/build/Caffeinate Toggle.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$here/Info.plist" "$app/Contents/Info.plist"
swiftc -O "$here/main.swift" -o "$app/Contents/MacOS/CaffeinateToggle"
codesign --force --sign - "$app"
echo "Built $app"
