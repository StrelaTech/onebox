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

echo "[1/3] Go-ядро (windows/amd64): onebox_core.dll + xray.exe"
mkdir -p "$ROOT/build/windows-core"
(cd "$ROOT/xray" && GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build \
    -trimpath -ldflags='-checklinkname=0 -s -w' \
    -o "$ROOT/build/windows-core/xray.exe" github.com/xtls/xray-core/main)
MINGW_CC="${MINGW_CC:-x86_64-w64-mingw32-gcc}"
if ! command -v "$MINGW_CC" >/dev/null 2>&1; then
    echo "Не найден Windows C-компилятор для cgo: $MINGW_CC" >&2
    echo "Установите mingw-w64 (x86_64-w64-mingw32-gcc) или задайте MINGW_CC." >&2
    exit 1
fi
(cd "$ROOT/core" && GOOS=windows GOARCH=amd64 CGO_ENABLED=1 CC="$MINGW_CC" go build \
    -buildmode=c-shared -trimpath -ldflags='-checklinkname=0 -s -w' \
    -o "$ROOT/build/windows-core/onebox_core.dll" ./cmd/onebox-ffi)
rm -f "$ROOT/build/windows-core/onebox_core.h"

echo "[2/3] сборка OneBox/"
PYTHON="${PYTHON:-}"
if [ -z "$PYTHON" ]; then
    for candidate in python3 python; do
        if command -v "$candidate" >/dev/null 2>&1 && "$candidate" -c 'import sys' >/dev/null 2>&1; then
            PYTHON="$candidate"
            break
        fi
    done
fi
if [ -z "$PYTHON" ]; then
    echo "Не найден Python 3 для упаковки архива" >&2
    exit 1
fi
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -a "$BUNDLE/." "$STAGE/"
if [ -f "$STAGE/onebox.exe" ] && [ ! -f "$STAGE/OneBox.exe" ]; then
    mv "$STAGE/onebox.exe" "$STAGE/OneBox.exe"
fi
cp "$ROOT/build/windows-core/onebox_core.dll" "$STAGE/onebox_core.dll"
cp "$ROOT/build/windows-core/xray.exe" "$STAGE/xray.exe"
if [ -f "$WINTUN_DLL" ]; then
    cp "$WINTUN_DLL" "$STAGE/wintun.dll"
else
    echo "ПРЕДУПРЕЖДЕНИЕ: $WINTUN_DLL не найден — выполните scripts/fetch-wintun.sh" >&2
fi
cp "$STAGE/OneBox.exe" "$ROOT/dist/OneBox.exe"

echo "[3/3] упаковка"
mkdir -p "$ROOT/dist"
rm -f "$ROOT/dist/OneBox-windows-x64.zip"
"$PYTHON" - "$ROOT/dist/windows" "OneBox" "$ROOT/dist/OneBox-windows-x64.zip" <<'PY'
import os
import sys
import zipfile

base, top, out_path = sys.argv[1:4]
top_dir = os.path.join(base, top)
with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as zf:
    for root, dirs, files in os.walk(top_dir):
        dirs.sort()
        files.sort()
        for name in files:
            full_path = os.path.join(root, name)
            arcname = os.path.relpath(full_path, base).replace(os.sep, "/")
            zf.write(full_path, arcname)
PY

echo "Готово:"
ls -lh "$ROOT/dist/OneBox.exe" "$ROOT/dist/OneBox-windows-x64.zip"
