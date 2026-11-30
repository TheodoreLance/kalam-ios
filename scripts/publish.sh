#!/usr/bin/env bash
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# One-command build + publish for SideStore / AltStore 1-tap updates via GitHub Releases.
#
# Usage:
#   ./scripts/publish.sh 1.0.0 "Initial release"
#   ./scripts/publish.sh 1.0.1 "Added new words and improved flashcards"

VERSION="${1:-}"
NOTES="${2:-Bug fixes and improvements.}"

if [[ -z "$VERSION" ]]; then
  echo "Usage: ./scripts/publish.sh <version> [release notes]"
  echo "Example: ./scripts/publish.sh 1.0.1 \"Added new phrases\""
  exit 1
fi

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"

if ! command -v gh >/dev/null 2>&1; then
  echo "Error: GitHub CLI (gh) is not installed. Run: brew install gh && gh auth login"
  exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
  echo "Error: Not logged into GitHub. Run: gh auth login"
  exit 1
fi

REPO_SLUG="$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || true)"
if [[ -z "$REPO_SLUG" ]]; then
  echo "Error: No GitHub remote found yet. Create the repo first:"
  echo "  gh repo create kalam-ios --public --source=. --remote=origin --push"
  exit 1
fi

# Bump MARKETING_VERSION and CURRENT_PROJECT_VERSION in Xcode project & project.yml
PBXPROJ="$PROJECT_DIR/Kalam.xcodeproj/project.pbxproj"
CURRENT_BUILD="$(grep -m1 'CURRENT_PROJECT_VERSION = ' "$PBXPROJ" | sed -E 's/[^0-9]*([0-9]+).*/\1/')"
NEXT_BUILD=$(( ${CURRENT_BUILD:-0} + 1 ))

echo "==> Setting version to $VERSION (build $NEXT_BUILD)..."
sed -i '' -E "s/MARKETING_VERSION = [^;]+;/MARKETING_VERSION = $VERSION;/g" "$PBXPROJ"
sed -i '' -E "s/CURRENT_PROJECT_VERSION = [^;]+;/CURRENT_PROJECT_VERSION = $NEXT_BUILD;/g" "$PBXPROJ"
sed -i '' -E "s/MARKETING_VERSION: \"[^\"]+\"/MARKETING_VERSION: \"$VERSION\"/g" "$PROJECT_DIR/project.yml"
sed -i '' -E "s/CURRENT_PROJECT_VERSION: \"[^\"]+\"/CURRENT_PROJECT_VERSION: \"$NEXT_BUILD\"/g" "$PROJECT_DIR/project.yml"

# Build the signed-entitlements .ipa
"$PROJECT_DIR/scripts/build_ipa.sh"

IPA_PATH="$PROJECT_DIR/build/Kalam.ipa"
IPA_SIZE="$(stat -f%z "$IPA_PATH")"
ISO_DATE="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
TAG="v$VERSION"
DOWNLOAD_URL="https://github.com/$REPO_SLUG/releases/download/$TAG/Kalam.ipa"
ICON_URL="https://raw.githubusercontent.com/$REPO_SLUG/main/assets/icon.png"

echo "==> Updating source.json..."
python3 - "$PROJECT_DIR/source.json" "$VERSION" "$NEXT_BUILD" "$ISO_DATE" "$NOTES" "$DOWNLOAD_URL" "$IPA_SIZE" "$ICON_URL" <<'PYEOF'
import json, sys

path, version, build_ver, iso_date, notes, download_url, size_str, icon_url = sys.argv[1:]
with open(path, "r", encoding="utf-8") as f:
    data = json.load(f)

data["iconURL"] = icon_url
app = data["apps"][0]
app["iconURL"] = icon_url

new_entry = {
    "version": version,
    "buildVersion": str(build_ver),
    "date": iso_date,
    "localizedDescription": notes,
    "downloadURL": download_url,
    "size": int(size_str),
    "minOSVersion": "17.0",
}

# Replace if this version already exists, otherwise prepend
versions = [v for v in app.get("versions", []) if v.get("version") != version]
versions.insert(0, new_entry)
app["versions"] = versions

with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PYEOF

echo "==> Committing and pushing to GitHub ($REPO_SLUG)..."
git add source.json Kalam.xcodeproj/project.pbxproj project.yml Kalam/Info.plist KalamWidgets/Info.plist 2>/dev/null || true
git add -A
if ! git diff --cached --quiet; then
  git commit -m "Release $TAG (build $NEXT_BUILD)"
fi
git push -u origin main

echo "==> Publishing GitHub Release $TAG..."
if gh release view "$TAG" >/dev/null 2>&1; then
  gh release upload "$TAG" "$IPA_PATH" --clobber
  gh release edit "$TAG" --notes "$NOTES"
else
  gh release create "$TAG" "$IPA_PATH" --title "Kalam $TAG" --notes "$NOTES"
fi

SOURCE_URL="https://raw.githubusercontent.com/$REPO_SLUG/main/source.json"
echo ""
echo "Published Kalam $TAG!"
echo "Add this Source URL once in SideStore / AltStore (Sources -> +):"
echo "  $SOURCE_URL"
