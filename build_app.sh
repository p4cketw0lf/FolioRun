#!/bin/zsh
set -euo pipefail

APP_NAME="FolioRun"
BUNDLE_ID="com.p4cketw0lf.FolioRun"
BUILD_DIR=".build/direct"
APP_BUNDLE="build/${APP_NAME}.app"
MODULE_CACHE="/tmp/swift-module-cache"
CLANG_CACHE="/tmp/clang-module-cache"

mkdir -p "${BUILD_DIR}" "${MODULE_CACHE}" "${CLANG_CACHE}"

echo "Compiling FileOrganizerCore..."
CLANG_MODULE_CACHE_PATH="${CLANG_CACHE}" swiftc \
    -O \
    -whole-module-optimization \
    -target arm64-apple-macosx14.0 \
    -parse-as-library \
    -module-name FileOrganizerCore \
    -emit-module \
    -emit-object \
    -module-cache-path "${MODULE_CACHE}" \
    -emit-module-path "${BUILD_DIR}/FileOrganizerCore.swiftmodule" \
    -o "${BUILD_DIR}/FileOrganizerCore.o" \
    Sources/FileOrganizerCore/*.swift

echo "Compiling FileOrganizer app..."
CLANG_MODULE_CACHE_PATH="${CLANG_CACHE}" swiftc \
    -O \
    -whole-module-optimization \
    -target arm64-apple-macosx14.0 \
    -parse-as-library \
    -I "${BUILD_DIR}" \
    -module-cache-path "${MODULE_CACHE}" \
    -o "${BUILD_DIR}/${APP_NAME}" \
    "${BUILD_DIR}/FileOrganizerCore.o" \
    Sources/FileOrganizerApp/*.swift \
    Sources/FileOrganizerApp/Views/*.swift

echo "Generating AppIcon.icns..."
ICONSET_DIR="${BUILD_DIR}/AppIcon.iconset"
rm -rf "${ICONSET_DIR}"
mkdir -p Resources
CLANG_MODULE_CACHE_PATH="${CLANG_CACHE}" swift \
    -module-cache-path "${MODULE_CACHE}" \
    scripts/generate_icon.swift "${ICONSET_DIR}"
iconutil -c icns "${ICONSET_DIR}" -o "Resources/AppIcon.icns"

echo "Assembling ${APP_BUNDLE}..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

cp "${BUILD_DIR}/${APP_NAME}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
cp "Resources/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"

cat > "${APP_BUNDLE}/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>FolioRun</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.3</string>
    <key>CFBundleVersion</key>
    <string>4</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

echo "Ad-hoc signing ${APP_BUNDLE}..."
codesign --force --deep --sign - "${APP_BUNDLE}"

echo "Done! App bundle created at: ${APP_BUNDLE}"
echo "To run: open \"${APP_BUNDLE}\""
