#!/bin/zsh
# Builds Suits.app from the SwiftPM targets. Usage: scripts/make-app.sh [debug|release]
set -euo pipefail
cd "$(dirname "$0")/.."
CONFIG=${1:-debug}
SCRATCH=.build-app
swift build -c "$CONFIG" --scratch-path "$SCRATCH" --product SuitsApp
BIN="$SCRATCH/$CONFIG/SuitsApp"
APP=build/Suits.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Fixtures"
cp "$BIN" "$APP/Contents/MacOS/Suits"
rsync -a --exclude runs Fixtures/icc-earnout "$APP/Contents/Resources/Fixtures/"
# The fictional GmbH matter, for "Try a guided assessment".
rsync -a --exclude runs Fixtures/gmbh-related-party "$APP/Contents/Resources/Fixtures/"
# Ship the 10-run live result with the sample, so the Results screen has something real to show.
mkdir -p "$APP/Contents/Resources/Fixtures/icc-earnout/runs"
rsync -a Fixtures/icc-earnout/runs/live-quick-10 "$APP/Contents/Resources/Fixtures/icc-earnout/runs/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Suits</string>
  <key>CFBundleDisplayName</key><string>Suits</string>
  <key>CFBundleIdentifier</key><string>com.suits.app</string>
  <key>CFBundleExecutable</key><string>Suits</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.2.0</string>
  <key>CFBundleVersion</key><string>2</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP" >/dev/null 2>&1 || true
echo "$APP"
