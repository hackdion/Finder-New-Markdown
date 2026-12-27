#!/bin/bash
# Read the finished image as a user would, never launch or register a second extension.
set -euo pipefail
cd "$(dirname "$0")/.."
DISK="${1:?Pass the path to a DMG}"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/finder-check.XXXXXXXX")"
MOUNT="$TMP/disk"
mkdir "$MOUNT" "$TMP/Applications"
attached=false
cleanup() {
    if $attached; then
        hdiutil detach "$MOUNT" >/dev/null || { echo "Unmount $MOUNT before cleanup" >&2; return 1; }
    fi
    rm -rf -- "$TMP"
}
trap cleanup EXIT
hdiutil verify "$DISK" >/dev/null
hdiutil attach -nobrowse -noautoopen -readonly -mountpoint "$MOUNT" "$DISK" >/dev/null
attached=true
[[ "$(readlink "$MOUNT/Applications")" == /Applications ]]
[[ -s "$MOUNT/.DS_Store" ]]
NAME="新建 Markdown 文档.app"
APP="$TMP/Applications/$NAME"
ditto "$MOUNT/$NAME" "$APP"
EXT="$APP/Contents/PlugIns/LocalMarkdownFinder.appex"
codesign --verify --deep --strict --all-architectures "$APP"
codesign --verify --strict --all-architectures "$EXT"
[[ -s "$APP/Contents/Resources/AppIcon.icns" ]]
cmp LICENSE "$APP/Contents/Resources/LICENSE"
cmp THIRD_PARTY_NOTICES.md "$APP/Contents/Resources/THIRD_PARTY_NOTICES.md"
cmp Resources/App.plist "$APP/Contents/Info.plist"
cmp Resources/Extension.plist "$EXT/Contents/Info.plist"
for executable in "$APP/Contents/MacOS/LocalMarkdown" "$EXT/Contents/MacOS/LocalMarkdownFinder"; do
    slices="$(xcrun lipo -archs "$executable")"
    echo "$(basename "$executable"): $slices"
    for arch in arm64 x86_64; do
        [[ " $slices " == *" $arch "* ]] || { echo "Missing $arch slice" >&2; exit 1; }
    done
    if LC_ALL=C grep -aFq "$HOME/" "$executable"; then
        echo "Unexpected local home path in $executable" >&2
        exit 1
    fi
done
if [[ "${2:-}" == --notarize ]]; then
    spctl --assess --type open --context context:primary-signature "$DISK"
    spctl --assess --type execute "$APP"
fi
echo "PASS disk image, Applications link, copied app, signatures, bundle versions, credits and universal binaries."
