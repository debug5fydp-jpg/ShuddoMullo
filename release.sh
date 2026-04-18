#!/bin/bash
# ShuddhoMullo release script.
#
# Bumps pubspec version, builds split APKs, uploads them to the public
# GitHub releases repo, and patches Firestore's `app_config/settings` doc
# so every installed client picks up the new version via the in-app
# update dialog on next launch.
#
# Usage:
#   ./release.sh                 # auto-bump patch: 1.0.0 -> 1.0.1
#   ./release.sh 2.1.0           # explicit version
#   ./release.sh 2.1.0 --force   # lock clients into the update dialog
#
# Prerequisites:
#   * `gh auth status` signed in as someone with push access to
#     faridislam-me/shuddhomullo-releases
#   * `gcloud auth login` signed in as an Owner of the shuddhomullo-demo
#     Firebase project (debug5fydp@gmail.com)
#   * Release keystore wired up (android/key.properties present) or the
#     debug keystore fallback will run — either is fine for demo.

set -e

RELEASES_REPO="faridislam-me/shuddhomullo-releases"
FIREBASE_PROJECT="shuddhomullo-demo"
APP_NAME_SLUG="shuddhomullo"
EXPECTED_GCLOUD_ACCOUNT="debug5fydp@gmail.com"
FORCE_UPDATE=false

for arg in "$@"; do
  if [ "$arg" = "--force" ]; then
    FORCE_UPDATE=true
  elif [ -z "$VERSION" ]; then
    VERSION=$arg
  fi
done

# Auto-increment patch version if no explicit version was passed.
if [ -z "$VERSION" ]; then
  CURRENT=$(grep "^version:" pubspec.yaml | sed 's/version: //' | sed 's/+.*//')
  MAJOR=$(echo "$CURRENT" | cut -d. -f1)
  MINOR=$(echo "$CURRENT" | cut -d. -f2)
  PATCH=$(echo "$CURRENT" | cut -d. -f3)
  VERSION="$MAJOR.$MINOR.$((PATCH + 1))"
  echo "Auto version: $CURRENT -> $VERSION"
fi

echo "=== Releasing v$VERSION ==="

# 0. Pull changelog from commits since the last release tag (or last 10
#    commits on the first release). Skips merge + Co-Authored-By lines so
#    the dialog stays clean.
LAST_TAG=$(git describe --tags --abbrev=0 2>/dev/null || echo "")
CHANGELOG_ITEMS=()
if [ -n "$LAST_TAG" ]; then
  echo "Generating changelog from commits since $LAST_TAG..."
  while IFS= read -r msg; do
    [[ "$msg" =~ ^Merge ]] && continue
    [[ "$msg" =~ ^Co-Authored-By ]] && continue
    [ -z "$msg" ] && continue
    CHANGELOG_ITEMS+=("$msg")
  done < <(git log "$LAST_TAG"..HEAD --pretty=format:"%s" --no-merges)
else
  echo "No previous release tag found. Using last 10 commits..."
  while IFS= read -r msg; do
    [[ "$msg" =~ ^Merge ]] && continue
    [[ "$msg" =~ ^Co-Authored-By ]] && continue
    [ -z "$msg" ] && continue
    CHANGELOG_ITEMS+=("$msg")
  done < <(git log -10 --pretty=format:"%s" --no-merges)
fi

if [ ${#CHANGELOG_ITEMS[@]} -gt 0 ]; then
  echo "  Changelog (${#CHANGELOG_ITEMS[@]} items):"
  for item in "${CHANGELOG_ITEMS[@]}"; do echo "    - $item"; done
fi
echo ""

# 1. Bump pubspec (patch version + build number — Android versionCode
#    uses the +N suffix, must strictly increase for Play Store in future).
echo "[1/4] Updating app version to $VERSION..."
CURRENT_BUILD=$(grep "^version:" pubspec.yaml | sed 's/.*+//')
NEW_BUILD=$((CURRENT_BUILD + 1))
sed -i "s/^version: .*/version: $VERSION+$NEW_BUILD/" pubspec.yaml

# 2. Build split APKs — one per ABI saves ~40% download size.
echo "[2/4] Building release APKs (split per ABI)..."
flutter build apk --release --split-per-abi

# 3. Push artefacts to the public GitHub releases repo.
echo "[3/4] Uploading APKs to GitHub Releases..."
APK_DIR="build/app/outputs/flutter-apk"
cp "$APK_DIR/app-arm64-v8a-release.apk"    "$APK_DIR/$APP_NAME_SLUG-arm64.apk"
cp "$APK_DIR/app-armeabi-v7a-release.apk"  "$APK_DIR/$APP_NAME_SLUG-arm32.apk"
cp "$APK_DIR/app-x86_64-release.apk"       "$APK_DIR/$APP_NAME_SLUG-x86_64.apk"

gh release create "v$VERSION" \
  "$APK_DIR/$APP_NAME_SLUG-arm64.apk" \
  "$APK_DIR/$APP_NAME_SLUG-arm32.apk" \
  "$APK_DIR/$APP_NAME_SLUG-x86_64.apk" \
  --repo "$RELEASES_REPO" \
  --title "v$VERSION" \
  --notes "ShuddhoMullo v$VERSION — download the right APK for your device: arm64 (most modern phones), arm32 (older phones), x86_64 (emulators)."

# {arch} in the Firestore URL is replaced client-side by UpdateChecker so
# one stored URL serves all three split APKs.
DOWNLOAD_URL="https://github.com/$RELEASES_REPO/releases/download/v$VERSION/$APP_NAME_SLUG-{arch}.apk"

# 4. Update Firestore app_config/settings via REST + gcloud access token.
#    REST PATCH acts as upsert, so the first release creates the doc.
echo "[4/4] Updating Firestore..."
ACTIVE_ACCOUNT=$(gcloud config get-value account 2>/dev/null)
if [ "$ACTIVE_ACCOUNT" != "$EXPECTED_GCLOUD_ACCOUNT" ]; then
  echo "  Switching gcloud account: $ACTIVE_ACCOUNT -> $EXPECTED_GCLOUD_ACCOUNT"
  gcloud config set account "$EXPECTED_GCLOUD_ACCOUNT" 2>/dev/null
fi

ACCESS_TOKEN=$(gcloud auth print-access-token 2>&1)
if [ $? -ne 0 ]; then
  echo "Failed to get access token. Run: gcloud auth login $EXPECTED_GCLOUD_ACCOUNT"
  exit 1
fi

CHANGELOG_FIELD=""
if [ ${#CHANGELOG_ITEMS[@]} -gt 0 ]; then
  VALUES=""
  for item in "${CHANGELOG_ITEMS[@]}"; do
    escaped=$(echo "$item" | sed 's/"/\\"/g')
    [ -n "$VALUES" ] && VALUES="$VALUES,"
    VALUES="${VALUES}{\"stringValue\": \"$escaped\"}"
  done
  CHANGELOG_FIELD=",\"changelog\": {\"arrayValue\": {\"values\": [$VALUES]}}"
else
  CHANGELOG_FIELD=",\"changelog\": {\"arrayValue\": {}}"
fi

RESPONSE=$(curl -s -w "\n%{http_code}" -X PATCH \
  "https://firestore.googleapis.com/v1/projects/$FIREBASE_PROJECT/databases/(default)/documents/app_config/settings?updateMask.fieldPaths=latestVersion&updateMask.fieldPaths=updateUrl&updateMask.fieldPaths=forceUpdate&updateMask.fieldPaths=changelog" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{
    \"fields\": {
      \"latestVersion\": {\"stringValue\": \"$VERSION\"},
      \"updateUrl\": {\"stringValue\": \"$DOWNLOAD_URL\"},
      \"forceUpdate\": {\"booleanValue\": $FORCE_UPDATE}
      $CHANGELOG_FIELD
    }
  }")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  echo "  Firestore updated (latestVersion: $VERSION)"
else
  echo "  Firestore update failed (HTTP $HTTP_CODE)"
  echo "$RESPONSE" | sed '$d'
  exit 1
fi

echo ""
echo "=== Release v$VERSION complete ==="
echo "Download: $DOWNLOAD_URL"
echo ""
echo "Next:"
echo "  git add pubspec.yaml && git commit -m 'Release v$VERSION'"
echo "  git tag v$VERSION"
