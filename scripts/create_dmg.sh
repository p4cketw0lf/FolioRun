#!/bin/zsh
set -euo pipefail

APP_BUNDLE="${1:-build/FolioRun.app}"
OUTPUT_DMG="${2:-FolioRun.dmg}"
VOLUME_NAME="FolioRun"

if [[ ! -d "${APP_BUNDLE}" ]]; then
    echo "Error: App bundle not found at ${APP_BUNDLE}" >&2
    exit 1
fi

STAGING_DIR="build/dmg-staging"
RW_DMG="build/${VOLUME_NAME}-rw.dmg"
BG_PNG="build/dmg_background.png"

rm -rf "${STAGING_DIR}" "${RW_DMG}" "${OUTPUT_DMG}"
mkdir -p "${STAGING_DIR}/.background"

echo "Generating DMG background image..."
swift scripts/generate_dmg_background.swift "${BG_PNG}"
cp "${BG_PNG}" "${STAGING_DIR}/.background/background.png"

echo "Staging ${APP_BUNDLE} and Applications shortcut..."
ditto "${APP_BUNDLE}" "${STAGING_DIR}/${VOLUME_NAME}.app"
ln -s /Applications "${STAGING_DIR}/Applications"

# Detach any leftover mounted volume with the same name.
if [[ -d "/Volumes/${VOLUME_NAME}" ]]; then
    hdiutil detach "/Volumes/${VOLUME_NAME}" -force >/dev/null 2>&1 || true
fi

echo "Creating temporary read-write disk image..."
hdiutil create \
    -srcfolder "${STAGING_DIR}" \
    -volname "${VOLUME_NAME}" \
    -fs HFS+ \
    -fsargs "-c c=64,a=16,e=16" \
    -format UDRW \
    -size 50m \
    "${RW_DMG}" >/dev/null

echo "Mounting temporary disk image to apply Finder layout..."
ATTACH_OUTPUT=$(hdiutil attach -readwrite -noverify -noautoopen "${RW_DMG}")
DEVICE=$(echo "${ATTACH_OUTPUT}" | awk '/^\/dev\// { print $1; exit }')
MOUNT_POINT="/Volumes/${VOLUME_NAME}"

sleep 1

# Apply Finder window size, background image, and icon positions.
osascript <<EOF
tell application "Finder"
    tell disk "${VOLUME_NAME}"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {200, 140, 800, 500}
        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 112
        set background picture of viewOptions to file ".background:background.png"
        set position of item "${VOLUME_NAME}.app" of container window to {165, 165}
        set position of item "Applications" of container window to {435, 165}
        close
        open
        update without registering applications
        delay 1
        close
    end tell
end tell
EOF

# Make sure Finder flushes .DS_Store to the volume before detaching.
sync
sleep 1
hdiutil detach "${DEVICE}" -quiet

echo "Converting to compressed read-only ${OUTPUT_DMG}..."
hdiutil convert "${RW_DMG}" \
    -format UDZO \
    -imagekey zlib-level=9 \
    -o "${OUTPUT_DMG}" >/dev/null

rm -rf "${STAGING_DIR}" "${RW_DMG}" "${BG_PNG}"
echo "Created ${OUTPUT_DMG}"
