#!/bin/bash
# Build locally with the macOS SDK. No dependencies are downloaded.
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-}" in
  ""|--install|--test) ;;
  *) echo "Usage: bash build.sh [--test | --install]" >&2; exit 2 ;;
esac
if [[ "$(uname -s)" != Darwin ]]; then echo "Requires macOS." >&2; exit 1; fi
LABEL="新建 Markdown 文档"
DEST="$HOME/Applications/$LABEL.app"
if [[ "${1:-}" == --install && ( -e "$DEST" || -L "$DEST" ) ]]; then
    printf '保留现有应用，已停止安装。%s\n' "$DEST" >&2
    exit 1
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/finder-md.XXXXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT
TARGET="$(uname -m)-apple-macos14.0"
APP="$TMP/$LABEL.app"
EXT="$APP/Contents/PlugIns/LocalMarkdownFinder.appex"
ID="$(/usr/bin/plutil -extract CFBundleIdentifier raw Resources/Extension.plist)"
/usr/bin/plutil -lint Resources/{App.plist,Extension.plist,Extension.entitlements}
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$EXT/Contents/MacOS"
cp LICENSE THIRD_PARTY_NOTICES.md "$APP/Contents/Resources/"
cp Resources/App.plist "$APP/Contents/Info.plist"
cp Resources/Extension.plist "$EXT/Contents/Info.plist"

xcrun --sdk macosx swiftc -O -target "$TARGET" -framework Cocoa -framework FinderSync \
    Sources/{main,MarkdownFileCreator,Request}.swift -o "$APP/Contents/MacOS/LocalMarkdown"
xcrun --sdk macosx swiftc -O -target "$TARGET" -framework Cocoa -framework FinderSync \
    -parse-as-library -module-name LocalMarkdownFinder -Xlinker -e -Xlinker _NSExtensionMain \
    Sources/{FinderSync,Request}.swift -o "$EXT/Contents/MacOS/LocalMarkdownFinder"
/usr/bin/codesign --force --sign - --timestamp=none --entitlements Resources/Extension.entitlements "$EXT"
/usr/bin/codesign --force --sign - --timestamp=none "$APP"
/usr/bin/codesign --verify --deep --strict "$APP"

if [[ "${1:-}" == --test ]]; then
    xcrun --sdk macosx swiftc -target "$TARGET" Sources/{MarkdownFileCreator,Request}.swift \
        Tests/Tests.swift -o "$TMP/tests"
    "$TMP/tests" "$ID"
    echo "PASS build, local signature and tests. No installation."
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
