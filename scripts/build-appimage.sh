#!/usr/bin/env bash
# Собирает самодостаточный AppImage для Linux x86_64:
# приложение + встроенный JRE 21 + xray внутри одного файла.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VERSION:-26.1.1}"
CACHE="$ROOT/build/runtimes"
JRE_DIR="$CACHE/linux-jre21"
TOOLS="$ROOT/build/tools"
APPDIR="$ROOT/build/appimage/OneBox.AppDir"
OUT="$ROOT/dist/OneBox-${VERSION}-x86_64.AppImage"
JRE_URL="https://api.adoptium.net/v3/binary/latest/21/ga/linux/x64/jre/hotspot/normal/eclipse"
APPIMAGETOOL_URL="https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage"

echo "[1/5] подготовка дистрибутива"
"$ROOT/gradlew" --console=plain -q :desktop-app:prepareDesktopDist

echo "[2/5] Linux JRE"
if [ ! -x "$JRE_DIR/bin/java" ]; then
    mkdir -p "$CACHE"
    TMP="$(mktemp -d)"
    trap 'rm -rf "$TMP"' EXIT
    curl -sSL --fail --retry 4 --connect-timeout 20 --max-time 600 \
        -o "$TMP/jre.tar.gz" "$JRE_URL"
    mkdir -p "$TMP/unpack"
    tar xzf "$TMP/jre.tar.gz" -C "$TMP/unpack"
    SRC="$(find "$TMP/unpack" -maxdepth 1 -mindepth 1 -type d | head -1)"
    rm -rf "$JRE_DIR"
    mkdir -p "$JRE_DIR"
    cp -a "$SRC/." "$JRE_DIR/"
fi

echo "[3/5] AppDir"
rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr"
cp -a "$ROOT/dist/desktop/OneBox" "$APPDIR/usr/onebox"
rm -rf "$APPDIR/usr/onebox/runtime"
cp -a "$JRE_DIR" "$APPDIR/usr/onebox/runtime"

convert "$ROOT/app/src/main/res/mipmap-xxxhdpi/ic_launcher.webp" \
    -resize 512x512 "$APPDIR/onebox.png"

cat > "$APPDIR/onebox.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=OneBox
Comment=VPN-клиент OneBox (xray)
Exec=OneBox
Icon=onebox
Terminal=false
Categories=Network;Security;
X-AppImage-Version=${VERSION}
EOF

cat > "$APPDIR/AppRun" <<'EOF'
#!/bin/bash
set -e
APPDIR="$(cd "$(dirname "$0")" && pwd)"
APP="$APPDIR/usr/onebox"
export JAVA_HOME="$APP/runtime"
export PATH="$JAVA_HOME/bin:$PATH"
exec "$JAVA_HOME/bin/java" -Donebox.home="$APP" -cp "$APP/lib/*" \
    com.strela.onebox.desktop.MainKt "$@"
EOF
chmod +x "$APPDIR/AppRun"
# Gradle кладёт часть файлов с правами 0600; для AppImage нужен доступ на чтение всем.
chmod -R a+rX "$APPDIR"

echo "[4/5] appimagetool"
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

echo "[5/5] сборка AppImage"
ARCH=x86_64 "$TOOLS/appimagetool/squashfs-root/AppRun" "$APPDIR" "$OUT"
chmod +x "$OUT"

echo "Готово:"
ls -lh "$OUT"
