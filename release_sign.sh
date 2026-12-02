#!/bin/zsh
set -euo pipefail

APP_NAME="FolioRun"
APP_BUNDLE="build/${APP_NAME}.app"
NOTARIZE_ZIP="build/${APP_NAME}-notarize.zip"
FINAL_ZIP="${APP_NAME}.zip"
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

echo "1/6 Running unit tests..."
swift test

echo "2/6 Building ${APP_BUNDLE}..."
./build_app.sh

echo "3/6 Signing ${APP_BUNDLE} with Hardened Runtime..."
codesign --force --deep --options runtime --timestamp --sign "${SIGN_IDENTITY}" "${APP_BUNDLE}"
codesign --verify --deep --strict --verbose=2 "${APP_BUNDLE}"

echo "4/6 Submitting to Apple Notarization service (waiting for approval)..."
rm -f "${NOTARIZE_ZIP}" "${FINAL_ZIP}"
ditto -c -k --keepParent "${APP_BUNDLE}" "${NOTARIZE_ZIP}"
xcrun notarytool submit "${NOTARIZE_ZIP}" --keychain-profile "${NOTARY_PROFILE}" --wait
rm -f "${NOTARIZE_ZIP}"

echo "5/6 Stapling notarization ticket to ${APP_BUNDLE}..."
xcrun stapler staple "${APP_BUNDLE}"
xcrun stapler validate "${APP_BUNDLE}"

echo "6/6 Verifying Gatekeeper acceptance & creating ${FINAL_ZIP}..."
spctl --assess --type execute --verbose=4 "${APP_BUNDLE}"
ditto -c -k --keepParent "${APP_BUNDLE}" "${FINAL_ZIP}"

echo ""
echo "Success! Signed, notarized, and stapled:"
echo "  App bundle:  ${APP_BUNDLE}"
echo "  Release zip: ${FINAL_ZIP}"
