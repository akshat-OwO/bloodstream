#!/usr/bin/env bash
set -euo pipefail

# Packages Bloodstream.app for macOS with the Halftone Wave icon and signs all binaries.
BIN_DIR="${1:?usage: package-macos-app.sh BIN_DIR VERSION}"
VERSION="${2:-0.2.0}"
IDENTITY="${APPLE_SIGNING_IDENTITY:--}"

APP_DIR="${BIN_DIR}/Bloodstream.app"
rm -rf "${APP_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS" "${APP_DIR}/Contents/Resources"

cp "${BIN_DIR}/bloodstream_ui" "${APP_DIR}/Contents/MacOS/bloodstream_ui"
chmod 0755 "${APP_DIR}/Contents/MacOS/bloodstream_ui"
cp assets/icon.png "${APP_DIR}/Contents/Resources/icon.png"

cat > "${APP_DIR}/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>Bloodstream</string>
  <key>CFBundleDisplayName</key>
  <string>Bloodstream</string>
  <key>CFBundleIdentifier</key>
  <string>dev.bloodstream.app</string>
  <key>CFBundleVersion</key>
  <string>${VERSION}</string>
  <key>CFBundleShortVersionString</key>
  <string>${VERSION}</string>
  <key>CFBundleExecutable</key>
  <string>bloodstream_ui</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleIconFile</key>
  <string>icon.png</string>
  <key>LSMinimumSystemVersion</key>
  <string>15.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

# Sign CLI, daemon, UI binary, and Bloodstream.app bundle (Developer ID if provided, else stable ad-hoc).
SIGN_FLAGS=(--force --sign "${IDENTITY}")
if [ "${IDENTITY}" != "-" ]; then
  SIGN_FLAGS+=(--options runtime --timestamp)
fi

codesign "${SIGN_FLAGS[@]}" --identifier dev.bloodstream.cli "${BIN_DIR}/bloodstream"
codesign "${SIGN_FLAGS[@]}" --identifier dev.bloodstream.daemon "${BIN_DIR}/bloodstreamd"
codesign "${SIGN_FLAGS[@]}" --identifier dev.bloodstream.ui "${BIN_DIR}/bloodstream_ui"
codesign "${SIGN_FLAGS[@]}" --deep --identifier dev.bloodstream.app "${APP_DIR}"
codesign --verify --deep --strict "${APP_DIR}"
echo "ok: packaged and signed Bloodstream.app (identity=${IDENTITY})"
