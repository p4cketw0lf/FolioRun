#!/bin/zsh
set -euo pipefail

APP_NAME="FolioRun"
APP_BUNDLE="build/${APP_NAME}.app"
FINAL_DMG="${APP_NAME}.dmg"
NOTARY_PROFILE="${NOTARY_PROFILE:-FolioRunNotary}"

# Auto-detect the installed Developer ID Application identity unless SIGN_IDENTITY is set.
if [[ -z "${SIGN_IDENTITY:-}" ]]; then
    SIGN_IDENTITY=$(security find-identity -v -p codesigning | awk -F'"' '/Developer ID Application:/ { print $2; exit }')
fi

if [[ -z "${SIGN_IDENTITY:-}" ]]; then
    echo "Error: No valid 'Developer ID Application' certificate found in Keychain." >&2
    exit 1
fi

echo "Using signing identity: ${SIGN_IDENTITY}"
echo "Using notary profile:   ${NOTARY_PROFILE}"

echo "1/7 Running unit tests..."
swift test

echo "2/7 Building ${APP_BUNDLE}..."
./build_app.sh

echo "3/7 Signing ${APP_BUNDLE} with Hardened Runtime..."
codesign --force --deep --options runtime --timestamp --sign "${SIGN_IDENTITY}" "${APP_BUNDLE}"
codesign --verify --deep --strict --verbose=2 "${APP_BUNDLE}"

echo "4/7 Creating ${FINAL_DMG} installer..."
rm -f "${FINAL_DMG}"
./scripts/create_dmg.sh "${APP_BUNDLE}" "${FINAL_DMG}"

echo "5/7 Signing ${FINAL_DMG}..."
codesign --force --timestamp --sign "${SIGN_IDENTITY}" "${FINAL_DMG}"
codesign --verify --verbose=2 "${FINAL_DMG}"

echo "6/7 Submitting ${FINAL_DMG} to Apple Notarization service (waiting for approval)..."
xcrun notarytool submit "${FINAL_DMG}" --keychain-profile "${NOTARY_PROFILE}" --wait

echo "7/7 Stapling & verifying Gatekeeper acceptance for ${FINAL_DMG}..."
xcrun stapler staple "${FINAL_DMG}"
xcrun stapler validate "${FINAL_DMG}"
spctl --assess --type open --context context:primary-signature --verbose=4 "${FINAL_DMG}"

echo ""
echo "Success! Signed, notarized, and stapled:"
echo "  App bundle:    ${APP_BUNDLE}"
echo "  Installer DMG: ${FINAL_DMG}"
