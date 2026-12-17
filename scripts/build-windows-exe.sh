#!/usr/bin/env bash
# Собирает Windows-дистрибутив OneBox из Flutter-сборки и Go-ядра.
#
# Требуется заранее собранный Flutter Windows bundle:
#   cd app && flutter build windows --release
# (удобнее запускать на Windows; на Linux можно указать готовый каталог
#  через FLUTTER_WINDOWS_BUNDLE=/path/to/Release).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE="${FLUTTER_WINDOWS_BUNDLE:-$ROOT/app/build/windows/x64/runner/Release}"
STAGE="$ROOT/dist/windows/OneBox"
WINTUN_DLL="$ROOT/dist/wintun/amd64/wintun.dll"

if [ ! -d "$BUNDLE" ]; then
    echo "Не найден Flutter Windows bundle: $BUNDLE" >&2
    echo "Соберите его на Windows: cd app && flutter build windows --release" >&2
    exit 1
fi
if [ ! -f "$BUNDLE/onebox.exe" ] && [ ! -f "$BUNDLE/OneBox.exe" ]; then
    echo "В bundle нет onebox.exe: $BUNDLE" >&2
    exit 1
fi

echo "[1/3] Go-ядро onebox-core.exe (windows/amd64)"
mkdir -p "$ROOT/build/windows-core"
(cd "$ROOT/core" && GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build \
    -trimpath -ldflags='-checklinkname=0 -s -w' \
    -o "$ROOT/build/windows-core/onebox-core.exe" ./cmd/onebox-core)

echo "[2/3] сборка OneBox/"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -a "$BUNDLE/." "$STAGE/"
if [ -f "$STAGE/onebox.exe" ] && [ ! -f "$STAGE/OneBox.exe" ]; then
    mv "$STAGE/onebox.exe" "$STAGE/OneBox.exe"
fi
cp "$ROOT/build/windows-core/onebox-core.exe" "$STAGE/onebox-core.exe"
if [ -f "$WINTUN_DLL" ]; then
    cp "$WINTUN_DLL" "$STAGE/wintun.dll"
else
    echo "ПРЕДУПРЕЖДЕНИЕ: $WINTUN_DLL не найден — выполните scripts/fetch-wintun.sh" >&2
fi
cp "$STAGE/OneBox.exe" "$ROOT/dist/OneBox.exe"

echo "[3/3] упаковка"
mkdir -p "$ROOT/dist"
rm -f "$ROOT/dist/OneBox-windows-x64.zip"
(cd "$ROOT/dist/windows" && zip -qr "$ROOT/dist/OneBox-windows-x64.zip" OneBox)

echo "Готово:"
ls -lh "$ROOT/dist/OneBox.exe" "$ROOT/dist/OneBox-windows-x64.zip"
