#!/bin/sh
# Copy the website into the native app bundle.
# Xcode runs this on every build. From the repo you can also run:
#   apple/scripts/sync-web.sh
# That writes a preview copy to apple/build/Web. It does not change the website.
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)

if [ -n "${TARGET_BUILD_DIR:-}" ] && [ -n "${UNLOCALIZED_RESOURCES_FOLDER_PATH:-}" ]; then
  DEST="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/Web"
else
  DEST="${SCRIPT_DIR}/../build/Web"
fi

rm -rf "$DEST"
mkdir -p "$DEST/icons" "$DEST/styles" "$DEST/fonts"

cp "$REPO_ROOT/index.html" "$DEST/index.html"
cp "$REPO_ROOT/privacy.html" "$DEST/privacy.html"
cp "$REPO_ROOT/support.html" "$DEST/support.html"
cp "$REPO_ROOT/manifest.webmanifest" "$DEST/manifest.webmanifest"
cp "$REPO_ROOT/sw.js" "$DEST/sw.js"
cp "$REPO_ROOT/icons/"*.png "$DEST/icons/"
cp "$REPO_ROOT/icons/"*.svg "$DEST/icons/"
cp "$REPO_ROOT/styles/"*.css "$DEST/styles/"
cp "$REPO_ROOT/styles/"*.svg "$DEST/styles/"
cp "$REPO_ROOT/fonts/"* "$DEST/fonts/"

test -s "$DEST/index.html"
grep -q "comic-writing-room-v1" "$DEST/index.html"
echo "Copied the writing room into $DEST"
