#!/usr/bin/env bash
# Собирает самодостаточный Windows-пакет: OneBox.exe + встроенный JRE 21 + xray.
# Запуск лаунчера не требует установленной Java.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="$ROOT/build/runtimes"
JRE_DIR="$CACHE/windows-jre21"
STAGE="$ROOT/dist/windows/OneBox"
JRE_URL="https://api.adoptium.net/v3/binary/latest/21/ga/windows/x64/jre/hotspot/normal/eclipse"

echo "[1/4] подготовка дистрибутива"
"$ROOT/gradlew" --console=plain -q :desktop-app:prepareDesktopDist

echo "[2/4] Windows JRE"
if [ ! -x "$JRE_DIR/bin/javaw.exe" ]; then
    mkdir -p "$CACHE"
    TMP="$(mktemp -d)"
    trap 'rm -rf "$TMP"' EXIT
    curl -sSL --fail --retry 4 --connect-timeout 20 --max-time 600 \
        -o "$TMP/jre.zip" "$JRE_URL"
    mkdir -p "$TMP/unpack"
    unzip -q "$TMP/jre.zip" -d "$TMP/unpack"
    SRC="$(find "$TMP/unpack" -maxdepth 1 -mindepth 1 -type d | head -1)"
    rm -rf "$JRE_DIR"
    mkdir -p "$JRE_DIR"
    cp -a "$SRC/." "$JRE_DIR/"
fi

echo "[3/4] сборка OneBox.exe"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -a "$ROOT/dist/desktop/OneBox/." "$STAGE/"
rm -rf "$STAGE/runtime"
cp -a "$JRE_DIR" "$STAGE/runtime"

mkdir -p "$ROOT/build/windows-launcher"
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath \
    -ldflags "-s -w -H windowsgui" \
    -o "$STAGE/OneBox.exe" "$ROOT/scripts/windows-launcher/main.go"
cp "$STAGE/OneBox.exe" "$ROOT/dist/OneBox.exe"

echo "[4/4] упаковка"
mkdir -p "$ROOT/dist"
rm -f "$ROOT/dist/OneBox-windows-x64.zip"
(cd "$ROOT/dist/windows" && zip -qr "$ROOT/dist/OneBox-windows-x64.zip" OneBox)

echo "Готово:"
ls -lh "$ROOT/dist/OneBox.exe" "$ROOT/dist/OneBox-windows-x64.zip"
