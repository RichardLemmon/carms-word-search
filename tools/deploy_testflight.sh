#!/usr/bin/env bash
# Archive, export, and upload Carms Word Search to TestFlight / App Store Connect.
# Auto-increments the build number before each run so every upload has a fresh
# CFBundleVersion (App Store Connect rejects duplicates).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

CONFIG="$SCRIPT_DIR/.testflight-config.sh"
if [[ ! -f "$CONFIG" ]]; then
  echo "Missing $CONFIG — set ASC_KEY_ID and ASC_ISSUER_ID there." >&2
  exit 1
fi
# shellcheck disable=SC1090
source "$CONFIG"
: "${ASC_KEY_ID:?missing in $CONFIG}"
: "${ASC_ISSUER_ID:?missing in $CONFIG}"

INFO_PLIST="CarmsWordSearch/Resources/Info.plist"
ARCHIVE_PATH="build/CarmsWordSearch.xcarchive"
EXPORT_PATH="build/export"
EXPORT_OPTS="tools/export-options.plist"
SCHEME="CarmsWordSearch"
PROJECT="CarmsWordSearch.xcodeproj"

# 1. Bump build number.
CURRENT_BUILD=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$INFO_PLIST")
NEXT_BUILD=$((CURRENT_BUILD + 1))
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $NEXT_BUILD" "$INFO_PLIST"
MARKETING=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$INFO_PLIST")
echo "==> Build: $CURRENT_BUILD → $NEXT_BUILD  (marketing $MARKETING)"

# 2. Regenerate Xcode project (XcodeGen picks up any new files).
xcodegen generate >/dev/null

# 3. Clean previous archive artefacts.
rm -rf "$ARCHIVE_PATH" "$EXPORT_PATH"

# 4. Archive for iOS device.
echo "==> Archiving..."
xcodebuild archive \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE_PATH" \
  -configuration Release \
  -allowProvisioningUpdates \
  -quiet

# 5. Export signed IPA.
echo "==> Exporting IPA..."
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_PATH" \
  -exportOptionsPlist "$EXPORT_OPTS" \
  -allowProvisioningUpdates \
  -quiet

IPA_PATH="$(find "$EXPORT_PATH" -name '*.ipa' -type f | head -1)"
if [[ -z "$IPA_PATH" ]]; then
  echo "No .ipa found in $EXPORT_PATH — export failed." >&2
  exit 1
fi
echo "==> IPA: $IPA_PATH"

# 6. Upload to App Store Connect.
echo "==> Uploading to App Store Connect..."
xcrun altool --upload-app \
  --type ios \
  --file "$IPA_PATH" \
  --apiKey "$ASC_KEY_ID" \
  --apiIssuer "$ASC_ISSUER_ID"

cat <<EOF

==> Done. Upload accepted.

Next steps:
  1. Open https://appstoreconnect.apple.com/apps → Carms Word Search → TestFlight.
  2. Wait 5–20 minutes for processing. Build $NEXT_BUILD will appear once ready.
  3. Apple will ask one yes/no question about encryption — answer 'No'
     (already declared in Info.plist via ITSAppUsesNonExemptEncryption=false,
     but the web UI sometimes still asks).
  4. Add your Mom's Apple ID as an internal or external tester:
       - Internal: instant access, but she must be in your App Store Connect
         "Users and Access" list.
       - External: invite via her email; one-time Apple review (~24h) on the
         first external build, then every subsequent build is auto-released.
  5. Commit the build-number bump: git add $INFO_PLIST && git commit -m "bump build to $NEXT_BUILD"
EOF
