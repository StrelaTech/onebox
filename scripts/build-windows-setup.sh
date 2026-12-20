#!/usr/bin/env bash
# Собирает установщик Windows: setup.exe = лаунчер-установщик + zip-полезная нагрузка.
# Установка идёт в %LOCALAPPDATA%\Programs\OneBox без прав администратора.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VERSION:-26.1.6}"
WORK="$ROOT/build/windows-setup"
STUB="$WORK/setup-stub.exe"
ZIP="$ROOT/dist/OneBox-windows-x64.zip"
OUT="$ROOT/dist/OneBox-${VERSION}-setup.exe"

echo "[1/3] Windows-дистрибутив"
"$ROOT/scripts/build-windows-exe.sh"

echo "[2/3] сборка установщика"
rm -rf "$WORK"
mkdir -p "$WORK"
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath \
    -ldflags "-s -w -H windowsgui -X main.appVersion=${VERSION}" \
    -o "$STUB" "$ROOT/scripts/windows-setup/main.go"

echo "[3/3] добавление полезной нагрузки"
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
    echo "Не найден Python 3 для сборки установщика" >&2
    exit 1
fi
"$PYTHON" - "$STUB" "$ZIP" "$OUT" <<'PY'
import struct, sys
stub_path, zip_path, out_path = sys.argv[1:4]
stub = open(stub_path, "rb").read()
payload = open(zip_path, "rb").read()
magic = b"ONEBOXS1"
with open(out_path, "wb") as out:
    out.write(stub)
    out.write(payload)
    out.write(magic)
    out.write(struct.pack("<Q", len(payload)))
print(f"stub={len(stub)} payload={len(payload)} total={len(stub)+len(payload)+16}")
PY
chmod +x "$OUT"

echo "Готово:"
ls -lh "$OUT"
