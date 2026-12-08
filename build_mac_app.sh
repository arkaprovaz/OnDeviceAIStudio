#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

APP_NAME="OnDeviceAIStudio"
APP_BUNDLE="${APP_NAME}.app"
TARGET_OS="arm64-apple-macosx26.0"

echo "Building ${APP_BUNDLE}..."

rm -rf "${APP_BUNDLE}" /tmp/ondeviceai_app_build
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources" /tmp/ondeviceai_app_build

# 1. Generate app icon (.icns)
swift -module-cache-path /tmp/swift-module-cache Scripts/make_icon.swift "${APP_BUNDLE}/Contents/Resources/${APP_NAME}.icns"

# 2. Compile Swift sources
swiftc -O -whole-module-optimization -parse-as-library \
    -target "${TARGET_OS}" \
    -module-cache-path /tmp/swift-module-cache \
    Sources/OnDeviceAIStudio/App/*.swift \
    Sources/OnDeviceAIStudio/Models/*.swift \
    Sources/OnDeviceAIStudio/Services/*.swift \
    Sources/OnDeviceAIStudio/Views/*.swift \
    -o "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}" \
    -framework SwiftUI \
    -framework AppKit \
    -framework FoundationModels \
    -framework NaturalLanguage \
    -framework Vision \
    -framework PDFKit \
    -framework UniformTypeIdentifiers

strip -x "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
echo -n "APPL????" > "${APP_BUNDLE}/Contents/PkgInfo"

# 3. Write Info.plist
cat << 'EOF' > "${APP_BUNDLE}/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>OnDeviceAIStudio</string>
    <key>CFBundleIdentifier</key>
    <string>com.arkaprova.OnDeviceAIStudio</string>
    <key>CFBundleName</key>
    <string>OnDevice AI Studio</string>
    <key>CFBundleDisplayName</key>
    <string>OnDevice AI Studio</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleIconFile</key>
    <string>OnDeviceAIStudio.icns</string>
    <key>LSMinimumSystemVersion</key>
    <string>26.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

# 4. Ad-hoc codesign
codesign --force --deep --sign - "${APP_BUNDLE}"
touch "${APP_BUNDLE}"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f -R "${APP_BUNDLE}" 2>/dev/null || true

rm -rf /tmp/ondeviceai_app_build /tmp/OnDeviceAIStudio.iconset
echo "Built ${APP_BUNDLE} successfully!"
