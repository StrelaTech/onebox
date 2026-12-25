#!/usr/bin/env bash
# Собирает самодостаточный AppImage для Linux x86_64:
# Flutter-приложение + FFI-библиотека ядра + отдельный бинарь xray.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VERSION:-26.1.8}"
FLUTTER="${FLUTTER_BIN:-flutter}"
TOOLS="$ROOT/build/tools"
APPDIR="$ROOT/build/appimage/OneBox.AppDir"
BUNDLE="$ROOT/app/build/linux/x64/release/bundle"
OUT="$ROOT/dist/OneBox-${VERSION}-x86_64.AppImage"
ICON_SRC="$ROOT/scripts/ic_launcher.png"
APPIMAGETOOL_URL="https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage"

echo "[1/4] Flutter Linux release"
(cd "$ROOT/app" && "$FLUTTER" build linux --release)

echo "[2/4] Go-ядро (linux/amd64): libonebox_core.so + xray"
(cd "$ROOT/core" && GOOS=linux GOARCH=amd64 CGO_ENABLED=1 go build \
    -buildmode=c-shared -trimpath -ldflags='-checklinkname=0 -s -w' \
    -o "$BUNDLE/libonebox_core.so" ./cmd/onebox-ffi)
rm -f "$BUNDLE/libonebox_core.h"
(cd "$ROOT/xray" && GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build \
    -trimpath -ldflags='-checklinkname=0 -s -w' \
    -o "$BUNDLE/xray" github.com/xtls/xray-core/main)

echo "[3/4] AppDir"
rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/onebox"
cp -a "$BUNDLE/." "$APPDIR/usr/onebox/"
chmod 755 "$APPDIR/usr/onebox/onebox" "$APPDIR/usr/onebox/libonebox_core.so" "$APPDIR/usr/onebox/xray"

if [ -f "$ICON_SRC" ]; then
    convert "$ICON_SRC" -resize 512x512 "$APPDIR/onebox.png"
else
    convert -size 512x512 xc:'#1f6feb' -fill white -gravity center \
        -pointsize 160 -annotate 0 'OB' "$APPDIR/onebox.png"
fi

cat > "$APPDIR/onebox.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=OneBox
Comment=VPN-клиент OneBox (xray)
Exec=onebox %u
Icon=onebox
Terminal=false
Categories=Network;Security;
MimeType=x-scheme-handler/onebox;
X-AppImage-Version=${VERSION}
EOF

cat > "$APPDIR/AppRun" <<'EOF'
#!/bin/bash
set -e
APPDIR="$(cd "$(dirname "$0")" && pwd)"
exec "$APPDIR/usr/onebox/onebox" "$@"
EOF
chmod +x "$APPDIR/AppRun"
# Gradle/Flutter кладёт часть файлов с правами 0600; для AppImage нужен доступ на чтение всем.
chmod -R a+rX "$APPDIR"

echo "[4/4] appimagetool"
mkdir -p "$TOOLS"
if [ ! -x "$TOOLS/appimagetool-x86_64.AppImage" ]; then
    curl -sSL --fail --retry 4 --connect-timeout 20 --max-time 300 \
        -o "$TOOLS/appimagetool-x86_64.AppImage" "$APPIMAGETOOL_URL"
    chmod +x "$TOOLS/appimagetool-x86_64.AppImage"
fi
if [ ! -x "$TOOLS/appimagetool/squashfs-root/AppRun" ]; then
    rm -rf "$TOOLS/appimagetool"
    mkdir -p "$TOOLS/appimagetool"
    (cd "$TOOLS/appimagetool" && "$TOOLS/appimagetool-x86_64.AppImage" --appimage-extract >/dev/null)
fi

mkdir -p "$ROOT/dist"
ARCH=x86_64 "$TOOLS/appimagetool/squashfs-root/AppRun" "$APPDIR" "$OUT"
chmod +x "$OUT"

echo "Готово:"
ls -lh "$OUT"
