#!/bin/bash
# Local builds use the macOS SDK. Only packaging requires dmgbuild.
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-}"
PACKAGE=false
SIGN=(--sign - --timestamp=none)
case "$MODE" in
  ""|--install|--test) ;;
  --dmg|--notarize)
    PACKAGE=true
    DMGBUILD="${DMGBUILD:-$PWD/.build/package-env/bin/dmgbuild}"
    if [[ ! -x "$DMGBUILD" ]]; then
        echo "Install Packaging/requirements.txt in .build/package-env first. See Packaging/README.md." >&2
        exit 1
    fi
    if [[ "$MODE" == --notarize ]]; then
        : "${NOTARY_PROFILE:?Set the name of a notarytool keychain profile}"
        if [[ "${DEVELOPER_ID_APPLICATION:-}" != 'Developer ID Application: '* ]]; then
            echo "A Developer ID Application identity is required." >&2
            exit 1
        fi
        SIGN=(--sign "$DEVELOPER_ID_APPLICATION" --options runtime --timestamp)
    fi
    ;;
  *) echo "Usage: bash build.sh [--test | --install | --dmg | --notarize]" >&2; exit 2 ;;
esac
if [[ "$(uname -s)" != Darwin ]]; then echo "Requires macOS." >&2; exit 1; fi
LABEL="新建 Markdown 文档"
DEST="$HOME/Applications/$LABEL.app"
if [[ "$MODE" == --install ]]; then
    for existing in "$DEST" "/Applications/$LABEL.app"; do
        if [[ -e "$existing" || -L "$existing" ]]; then
            printf '保留现有应用，已停止安装。%s\n' "$existing" >&2
            exit 1
        fi
    done
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/finder-md.XXXXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT
ARCHS=("$(uname -m)")
if $PACKAGE; then ARCHS=(arm64 x86_64); fi
APP="$TMP/$LABEL.app"
EXT="$APP/Contents/PlugIns/LocalMarkdownFinder.appex"
ID="$(/usr/bin/plutil -extract CFBundleIdentifier raw Resources/Extension.plist)"
VERSION="$(/usr/bin/plutil -extract CFBundleShortVersionString raw Resources/App.plist)"
/usr/bin/plutil -lint Resources/{App.plist,Extension.plist,Extension.entitlements}
for key in CFBundleVersion CFBundleShortVersionString LSMinimumSystemVersion; do
    [[ "$(plutil -extract "$key" raw Resources/App.plist)" == "$(plutil -extract "$key" raw Resources/Extension.plist)" ]] || {
        echo "The host and Finder extension disagree on $key" >&2
        exit 1
    }
done
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$EXT/Contents/MacOS"
cp LICENSE THIRD_PARTY_NOTICES.md "$APP/Contents/Resources/"
cp Resources/App.plist "$APP/Contents/Info.plist"
cp Resources/Extension.plist "$EXT/Contents/Info.plist"

if $PACKAGE; then
    ART=preview
    if [[ "$MODE" == --notarize ]]; then ART=distribution; fi
    xcrun --sdk macosx swift Packaging/Artwork.swift "$TMP" "$ART"
else
    xcrun --sdk macosx swift Packaging/Artwork.swift "$TMP"
fi
iconutil -c icns "$TMP/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"

for arch in "${ARCHS[@]}"; do
    TARGET="$arch-apple-macos14.0"
    mkdir -p "$TMP/$arch"
    xcrun --sdk macosx swiftc -O -target "$TARGET" -framework Cocoa -framework FinderSync \
        Sources/{main,MarkdownFileCreator,Request,Installation,Setup}.swift -o "$TMP/$arch/LocalMarkdown"
    xcrun --sdk macosx swiftc -O -target "$TARGET" -framework Cocoa -framework FinderSync \
        -parse-as-library -module-name LocalMarkdownFinder -Xlinker -e -Xlinker _NSExtensionMain \
        Sources/{FinderSync,Request}.swift -o "$TMP/$arch/LocalMarkdownFinder"
done
xcrun lipo -create "$TMP"/*/LocalMarkdown -output "$APP/Contents/MacOS/LocalMarkdown"
xcrun lipo -create "$TMP"/*/LocalMarkdownFinder -output "$EXT/Contents/MacOS/LocalMarkdownFinder"
/usr/bin/codesign --force "${SIGN[@]}" --entitlements Resources/Extension.entitlements "$EXT"
/usr/bin/codesign --force "${SIGN[@]}" "$APP"
/usr/bin/codesign --verify --deep --strict --all-architectures "$APP"

if [[ "$MODE" == --test ]] || $PACKAGE; then
    xcrun --sdk macosx swiftc -target "$(uname -m)-apple-macos14.0" Sources/{MarkdownFileCreator,Request,Installation}.swift \
        Tests/Tests.swift -o "$TMP/tests"
    "$TMP/tests" "$ID"
    echo "PASS build, signature and tests. No installation."
    if ! $PACKAGE; then exit 0; fi
fi

if $PACKAGE; then
    FILE="Finder-New-Markdown-$VERSION-universal"
    if [[ "$MODE" == --dmg ]]; then FILE="$FILE-preview"; fi
    DISK="$TMP/$FILE.dmg"
    "$DMGBUILD" -s Packaging/dmg.py -D "app=$APP" "Finder New Markdown" "$DISK"
    if [[ "$MODE" == --notarize ]]; then
        codesign --sign "$DEVELOPER_ID_APPLICATION" --timestamp "$DISK"
        xcrun notarytool submit "$DISK" --keychain-profile "$NOTARY_PROFILE" --wait
        xcrun stapler staple "$DISK"
        xcrun stapler validate "$DISK"
    fi
    bash Tests/verify-dmg.sh "$DISK" "$MODE"
    mkdir -p .build
    OUT="$(mktemp -d "$PWD/.build/package.XXXXXXXX")"
    mv "$DISK" "$OUT/"
    (cd "$OUT" && shasum -a 256 "$FILE.dmg" > SHA256SUMS && shasum -a 256 -c SHA256SUMS)
    printf 'Built %s/%s.dmg\n' "$OUT" "$FILE"
    exit 0
fi

if [[ "${1:-}" != --install ]]; then
    mkdir -p .build
    OUT="$(mktemp -d "$PWD/.build/build.XXXXXXXX")"
    mv "$APP" "$OUT/"
    printf 'Built %s\n' "$OUT/$LABEL.app"
    exit 0
fi

mkdir -p "$HOME/Applications"
mv -n "$APP" "$DEST"
[[ ! -e "$APP" ]] || { echo "Another copy already exists." >&2; exit 1; }
LSREG="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
EXT="$DEST/Contents/PlugIns/LocalMarkdownFinder.appex"
if [[ -x "$LSREG" ]]; then "$LSREG" -f "$DEST" || true; fi
/usr/bin/pluginkit -a "$EXT" || true
for attempt in {1..20}; do
    if /usr/bin/pluginkit -m -v -i "$ID" | grep -F "$EXT" >/dev/null; then
        /usr/bin/pluginkit -e use -i "$ID" || true
        if /usr/bin/pluginkit -m -v -i "$ID" | grep '^+' | grep -F "$EXT" >/dev/null; then
            printf '已启用。请在访达的本地文件夹空白处右键。\n'
            exit 0
        fi
        break
    fi
    sleep 0.5
done
printf '应用已放在 %s。请双击它，按提示在系统设置中启用访达扩展。\n' "$DEST" >&2
exit 1
